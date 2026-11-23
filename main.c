#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "cpu_state.h"
#include "sim_engine.h"
#include "memory.h"
#include "isa_registry.h"
#include "rv32i_base.h"
#include "rv32m.h"
#include "assembler.h"
#include "cli_display.h"
#include "pipeline_state.h"
#include "branch_predictor.h"
#include "rv32f.h"
#include "zicsr.h"

#define DEFAULT_MEM_SIZE   (1u << 20)   /* 1 MB */
#define DEFAULT_MAX_CYCLES 1000000ull

static void usage(const char *prog) {
    fprintf(stderr,
        "usage: %s <program.s> [options]\n"
        "  --batch              run to completion with no interaction, then dump state\n"
        "                       (5-stage pipeline with prediction unless --single-cycle)\n"
        "  --single-cycle       with --batch: use the single-cycle oracle engine\n"
        "  --predictor NAME     not-taken | btfn | 1bit | 2bit (default 2bit)\n"
        "  --hazard POLICY      forward (default) | stall\n"
        "  --trace              with the pipeline: print one line per cycle\n"
        "  --pipeline           Lab 3 sheet machine, stalling (no prediction)\n"
        "  --pipeline-forward   Lab 3 sheet machine, forwarding + load-use detection\n"
        "  --pipeline-sample    sample-suite timing mode; combine with --hazard none|stall|forward\n"
        "  --pipeline-raw       Lab 2 sample-suite pipeline with no hazard handling\n"
        "  --max-cycles N       cycle limit for batch/pipeline mode (default %llu)\n"
        "  --mem-size N         memory size in bytes (default %u)\n",
        prog, (unsigned long long)DEFAULT_MAX_CYCLES, DEFAULT_MEM_SIZE);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        usage(argv[0]);
        return 1;
    }

    const char *program_path = argv[1];
    int batch_mode = 0;
    int pipeline_mode = 0;
    int forwarding_mode = 0;
    int legacy_pipeline = 0;      /* --pipeline / --pipeline-forward: Lab 3 sheet machine */
    int sample_pipeline = 0;      /* supplied Lab 2/3 golden-test timing model */
    int raw_pipeline = 0;
    int hazard_enabled = 1;
    int single_cycle = 0;
    int trace = 0;
    int hazard_forward = 1;       /* Lab 4 default: forwarding hazard unit */
    const BranchPredictor *predictor = bp_default();
    uint64_t max_cycles = DEFAULT_MAX_CYCLES;
    uint32_t mem_size = DEFAULT_MEM_SIZE;

    for (int i = 2; i < argc; i++) {
        if (strcmp(argv[i], "--batch") == 0) {
            batch_mode = 1;
        } else if (strcmp(argv[i], "--pipeline") == 0) {
            pipeline_mode = 1;
            legacy_pipeline = 1;
            forwarding_mode = 0;
            batch_mode = 1;
        } else if (strcmp(argv[i], "--pipeline-forward") == 0) {
            pipeline_mode = 1;
            legacy_pipeline = 1;
            forwarding_mode = 1;
            batch_mode = 1;
        } else if (strcmp(argv[i], "--pipeline-sample") == 0) {
            pipeline_mode = 1;
            sample_pipeline = 1;
            batch_mode = 1;
        } else if (strcmp(argv[i], "--pipeline-raw") == 0) {
            pipeline_mode = 1;
            sample_pipeline = 1;
            raw_pipeline = 1;
            hazard_enabled = 0;
            hazard_forward = 0;
            batch_mode = 1;
        } else if (strcmp(argv[i], "--single-cycle") == 0) {
            single_cycle = 1;
        } else if (strcmp(argv[i], "--trace") == 0) {
            trace = 1;
        } else if (strcmp(argv[i], "--predictor") == 0 && i + 1 < argc) {
            predictor = bp_find(argv[++i]);
            if (!predictor) {
                fprintf(stderr, "unknown predictor '%s' (choose:", argv[i]);
                for (int k = 0; k < bp_count(); k++) fprintf(stderr, " %s", bp_at(k)->name);
                fprintf(stderr, ")\n");
                return 1;
            }
        } else if (strcmp(argv[i], "--hazard") == 0 && i + 1 < argc) {
            const char *h = argv[++i];
            if (strcmp(h, "forward") == 0) { hazard_forward = 1; hazard_enabled = 1; }
            else if (strcmp(h, "stall") == 0) { hazard_forward = 0; hazard_enabled = 1; }
            else if (strcmp(h, "none") == 0) { hazard_forward = 0; hazard_enabled = 0; }
            else { fprintf(stderr, "unknown hazard policy '%s' (choose: none forward stall)\n", h); return 1; }
        } else if (strcmp(argv[i], "--max-cycles") == 0 && i + 1 < argc) {
            max_cycles = strtoull(argv[++i], NULL, 0);
        } else if (strcmp(argv[i], "--mem-size") == 0 && i + 1 < argc) {
            mem_size = (uint32_t)strtoul(argv[++i], NULL, 0);
        } else {
            fprintf(stderr, "unrecognized option '%s'\n", argv[i]);
            usage(argv[0]);
            return 1;
        }
    }

    isa_registry_init();
    register_rv32i_base();
    register_rv32m();
    register_zicsr();
    register_rv32f();

    Memory mem;
    if (memory_init(&mem, mem_size) != 0) {
        fprintf(stderr, "error: could not allocate %u bytes of simulated memory\n", mem_size);
        return 1;
    }

    uint32_t entry_point = 0;
    AsmError err;
    AsmStatus asm_status = assemble_file(program_path, &mem, &entry_point, &err);
    if (asm_status != ASM_OK) {
        fprintf(stderr, "assembly error");
        if (err.line_number > 0) fprintf(stderr, " (line %d)", err.line_number);
        fprintf(stderr, ": %s\n", err.message);
        memory_free(&mem);
        return 1;
    }

    printf("assembled '%s' ok. entry point = 0x%08x\n", program_path, entry_point);

    CPUState cpu;
    cpu_reset(&cpu, entry_point);

    /* Lab 4: --batch means the predicting pipeline unless --single-cycle. */
    if (batch_mode && !single_cycle && !legacy_pipeline) {
        pipeline_mode = 1;
        forwarding_mode = hazard_forward;
    }

    SimEngine engine;
    if (pipeline_mode) {
        Pipeline pipeline;
        pipeline_init(&pipeline, forwarding_mode);
        if (sample_pipeline) pipeline_enable_sample(&pipeline, hazard_enabled, raw_pipeline);
        else if (!legacy_pipeline) pipeline_enable_lab4(&pipeline, predictor, trace);
        if (legacy_pipeline && !batch_mode)
            printf("running with 5-stage pipeline simulator (%s)...\n",
                   forwarding_mode ? "forwarding" : "stalling");
        sim_engine_init_pipeline(&engine, &cpu, &mem, &pipeline);
        if (batch_mode) {
            /* The reference UI's batch loop stops at architectural halt. The
               pipeline raises halt at retirement, after older work is complete. */
            run_batch(&engine, max_cycles, trace);
            if (!legacy_pipeline) pipeline_print_summary(&pipeline);
        } else {
            run_repl(&engine);
        }
        if (legacy_pipeline) {
            printf("\n--- Pipeline Execution Summary ---\n");
            printf("Total Cycles   : %llu\n", (unsigned long long)pipeline.cycles);
            printf("Instructions   : %llu\n", (unsigned long long)pipeline.retired);
            printf("Stalls         : %llu\n", (unsigned long long)pipeline.stalls);
            printf("Flushes        : %llu\n", (unsigned long long)pipeline.flushes);
            if (pipeline.cycles > 0)
                printf("CPI            : %.3f\n", (double)pipeline.cycles / (pipeline.retired ? pipeline.retired : 1));
        }
    } else {
        sim_engine_init_single(&engine, &cpu, &mem);
        if (batch_mode) run_batch(&engine, max_cycles, 0);
        else run_repl(&engine);
    }

    memory_free(&mem);
    return 0;
}



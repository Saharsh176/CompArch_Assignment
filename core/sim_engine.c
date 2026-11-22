#include "sim_engine.h"
#include "executor.h"
#include "pipeline_state.h"
#include <stdio.h>
#include <string.h>

static void single_step(SimEngine *e) { execute_cycle(e->cpu, e->mem); }
static int single_views(const SimEngine *e, PipelineStageView *v, int n) {
    if (n < 1) return 0;
    v[0] = (PipelineStageView){"SC", e->cpu->pc, e->cpu->status != CPU_RUNNING};
    return 1;
}
static void single_stats(const SimEngine *e, char *buf, uint32_t n) {
    snprintf(buf, n, "cycles          = %llu\n", (unsigned long long)e->cpu->cycle_count);
}
void sim_engine_init_single(SimEngine *e, CPUState *cpu, Memory *mem) {
    memset(e, 0, sizeof(*e)); e->name="single-cycle"; e->cpu=cpu; e->mem=mem;
    e->step=single_step; e->stage_views=single_views; e->format_stats=single_stats;
}
static void pipe_step(SimEngine *e) { Pipeline *p=(Pipeline *)e->impl; pipeline_cycle(p, e->cpu, e->mem); e->cpu->cycle_count=p->cycles; }
static int pipe_views(const SimEngine *e, PipelineStageView *v, int n) {
    const Pipeline *p=(const Pipeline *)e->impl; int k=0;
#define ADD(label_, valid_, pc_) do { if(k<n) v[k++]=(PipelineStageView){label_, pc_, !(valid_)}; } while(0)
    ADD("IF", e->cpu->status==CPU_RUNNING, e->cpu->pc);
    ADD("ID", p->if_id.valid, p->if_id.pc);
    ADD("EX", p->id_ex.valid, p->id_ex.pc);
    ADD("MEM", p->ex_mem.valid, p->ex_mem.pc);
    ADD("WB", p->mem_wb.valid, p->mem_wb.pc);
#undef ADD
    return k;
}
static void pipe_stats(const SimEngine *e, char *buf, uint32_t n) {
    const Pipeline *p=(const Pipeline *)e->impl;
    if (!p->lab4 && !p->sample_mode) {
        snprintf(buf,n,"pipeline: mode=%s cycles=%llu retired=%llu stalls=%llu flushes=%llu CPI=%.3f fwd_ex=%llu fwd_mem=%llu load_use=%llu\n",
          p->forwarding?"forward":"stall",(unsigned long long)p->cycles,
          (unsigned long long)p->retired,(unsigned long long)p->stalls,
          (unsigned long long)p->flushes,p->retired?(double)p->cycles/(double)p->retired:0.0,
          (unsigned long long)p->fwd_ex,(unsigned long long)p->fwd_mem,
          (unsigned long long)p->load_use_stalls);
    } else {
        snprintf(buf,n,
          "cycles          = %llu\nretired         = %llu\nstalls          = %llu\nbranches        = %llu\nmispredicts     = %llu\njal             = %llu\njalr            = %llu\nredirects       = %llu\nsquashed        = %llu\n",
          (unsigned long long)p->cycles,(unsigned long long)p->retired,
          (unsigned long long)p->stalls,(unsigned long long)p->branches,
          (unsigned long long)p->mispredicts,(unsigned long long)p->jal_count,
          (unsigned long long)p->jalr_count,(unsigned long long)p->redirects,
          (unsigned long long)p->squashed);
    }
}
void sim_engine_init_pipeline(SimEngine *e, CPUState *cpu, Memory *mem, Pipeline *p) {
    memset(e,0,sizeof(*e)); e->name="5-stage pipeline";e->cpu=cpu;e->mem=mem;e->impl=p;
    e->step=pipe_step;e->stage_views=pipe_views;e->format_stats=pipe_stats;
}

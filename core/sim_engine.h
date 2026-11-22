#ifndef SIM_ENGINE_H
#define SIM_ENGINE_H
#include <stdint.h>
#include "cpu_state.h"
#include "memory.h"
#define SIM_MAX_STAGES 8
typedef struct { const char *label; uint32_t pc; int is_bubble; } PipelineStageView;
typedef struct SimEngine SimEngine;
struct SimEngine {
    const char *name;
    CPUState *cpu;
    Memory *mem;
    void *impl;
    void (*step)(SimEngine *e);
    int (*stage_views)(const SimEngine *e, PipelineStageView *views, int max_views);
    void (*format_stats)(const SimEngine *e, char *buf, uint32_t buf_size);
};
void sim_engine_init_single(SimEngine *e, CPUState *cpu, Memory *mem);
struct Pipeline;
void sim_engine_init_pipeline(SimEngine *e, CPUState *cpu, Memory *mem, struct Pipeline *pipeline);
#endif

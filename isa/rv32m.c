#include "rv32m.h"
#include "isa_registry.h"
#include <stdint.h>
#include <limits.h>
static void op(CPUState*c,Memory*m,DecodedInstr*i){(void)m;uint32_t a=cpu_read_reg(c,i->rs1),b=cpu_read_reg(c,i->rs2),r=0;int32_t sa=(int32_t)a,sb=(int32_t)b;
 switch(i->funct3){case 0:r=(uint32_t)((uint64_t)a*b);break;case 1:r=(uint32_t)(((int64_t)sa*sb)>>32);break;case 2:r=(uint32_t)(((int64_t)sa*(int64_t)(uint64_t)b)>>32);break;case 3:r=(uint32_t)(((uint64_t)a*b)>>32);break;case 4:r=b==0?UINT32_MAX:(a==0x80000000u&&b==UINT32_MAX?0x80000000u:(uint32_t)(sa/sb));break;case 5:r=b==0?UINT32_MAX:a/b;break;case 6:r=b==0?a:(a==0x80000000u&&b==UINT32_MAX?0:(uint32_t)(sa%sb));break;case 7:r=b==0?a:a%b;break;}
 cpu_write_reg(c,i->rd,r);}
void register_rv32m(void){static const char*n[]={"mul","mulh","mulhsu","mulhu","div","divu","rem","remu"};for(uint32_t f=0;f<8;f++)register_instruction((InstructionHandler){n[f],0x33,f,1,FMT_R,op,0,0});}

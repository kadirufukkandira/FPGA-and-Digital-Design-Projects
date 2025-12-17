// softdivmul.c — RV32, no M extension
typedef unsigned int u32; typedef int s32;

u32 __udivsi3(u32 a, u32 b){ u32 q=0; for(int i=31;i>=0;i--){ u32 t=b<<i; if(t && t<=a){ a-=t; q|=1u<<i; } } return q; }
u32 __umodsi3(u32 a, u32 b){ u32 r=a; for(int i=31;i>=0;i--){ u32 t=b<<i; if(t && t<=r) r-=t; } return r; }
s32 __divsi3(s32 a, s32 b){ unsigned neg=(a<0)^(b<0); u32 ua=a<0?-a:a, ub=b<0?-b:b; u32 q=__udivsi3(ua,ub); return neg?-(s32)q:(s32)q; }
s32 __modsi3(s32 a, s32 b){ unsigned neg=(a<0); u32 ua=a<0?-a:a, ub=b<0?-b:b; u32 r=__umodsi3(ua,ub); return neg?-(s32)r:(s32)r; }
s32 __mulsi3(s32 a, s32 b){ unsigned neg=(a<0)^(b<0); u32 ua=a<0?-a:a, ub=b<0?-b:b; s32 r=0; while(ub){ if(ub&1) r+= (s32)ua; ua<<=1; ub>>=1; } return neg?-r:r; }

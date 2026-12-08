// Algorithm model for spec.md section 9. It is not the RTL.
// 10BASE-T receive: MarcosAsh first-order loop, with a Loom-style gain schedule. 2 samples per clock.
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
static uint64_t s=88172645463325252ULL; static inline uint64_t r(){s^=s<<13;s^=s>>7;s^=s<<17;return s;}
static inline double u(){return (r()>>11)*(1.0/9007199254740992.0);}
static double T[40000]; static int V[40000]; static unsigned char B[16000];
static int F=8; static int Z5=62,Z6=126; static int RND=0;
static int gainof(int mode,int seen){ if(mode<=0) return -mode; // constant shift
  int g = seen<2?1: seen<6?2: seen<14?3: seen<30?4: seen<Z5?5: seen<Z6?6:7; return g<mode?g:mode; }
static int one_frame(int n,double j,int shape,int nb,double ppm,double duty,int mode,int lost_pre){
  int nbits=0; for(int i=0;i<56-lost_pre;i++) B[nbits++]=!((i+lost_pre)&1); int sf[8]={1,0,1,0,1,0,1,1}; for(int i=0;i<8;i++) B[nbits++]=sf[i];
  int pre=nbits; int pat=r()%3; for(int i=0;i<8*nb;i++) B[nbits++]= pat==0? r()&1 : pat==1? (r()%8==0) : ((i>>2)&1)^(r()%16==0);
  int m=0,l=0; double t=200+100*u(),h=50*(1+ppm*1e-6);
  #define J() (shape==0? j*(2*u()-1) : ((r()&1)?j:-j))
  for(int i=0;i<nbits;i++) for(int k=0;k<2;k++){int v=k?B[i]:!B[i]; if(v!=l){T[m]=t+J();V[m++]=v;l=v;} t+=h;}
  if(!l){T[m]=t+J();V[m++]=1;} T[m]=t+300;V[m++]=0; double end=t+900;
  double dt=200.0/n, off=dt*duty; // clock period; falling sample offset
  int one=1<<F,bl=n*one,blank=3*bl/4,to=3*bl/2,st=0,c=0,last=0,sh=0,i=0,lv=0,seen=0,o=0; double tc=dt*u();
  for(;tc<end;tc+=dt){ int x[2]; for(int k=0;k<2;k++){double q=tc+(k?off:0); while(i<m&&T[i]<=q) lv=V[i++]; x[k]=lv;}
    int e0=x[0]^last,e1=x[1]^x[0]; last=x[1]; int k=-1; if(e0&&(st==0||c+one>=blank))k=0; else if(e1&&(st==0||c+2*one>=blank))k=1;
    if(k>=0){int at=c+(k+1)*one,af=(1-k)*one; if(!st){c=af;sh=x[k]<<7;st=1;seen=0;} else {int er=at-bl; c=er-((er+(RND?(1<<gainof(mode,seen))/2:0))>>gainof(mode,seen))+af; seen++; sh=(x[k]<<7)|(sh>>1);
        if(st==2){ if(pre+o>=nbits||B[pre+o]!=x[k]) return 1; o++; } else if(sh==0xd5) st=2; }}
    else if(st){c+=2*one; if(c>to){ if(st==2) return o!=nbits-pre; st=0;}}}
  return 1;}
int main(int a,char**v){ // usage: eth_rx_jitter FRAMES BYTES
 int N=a>1?atoi(v[1]):25000, nb=a>2?atoi(v[2]):64; double js[]={12,13.5,14,15};
 // {samples per bit, gain}: a negative gain is a constant shift, a positive gain is the last step of the schedule
 int cfg[][2]={{8,-3},{12,-3},{12,6}}; const char*nm[]={"40 MHz, constant 1/8 (MarcosAsh)","60 MHz, constant 1/8","60 MHz, schedule to 1/64 (spec 9.2)"};
 for(int sh=0;sh<2;sh++) for(int q=0;q<3;q++){ F=q<2?5:8; printf("%-10s %-36s",sh?"two-level":"uniform",nm[q]);
  for(int z=0;z<4;z++){int bad=0; for(int f=0;f<N;f++){double ppm=((int)(r()%3)-1)*200.0, d=0.45+0.05*(r()%3); bad+=one_frame(cfg[q][0],js[z],sh,nb,ppm,d,cfg[q][1],(r()%3)*8);} printf("  %gns %d/%d",js[z],bad,N);} puts(""); fflush(stdout);} }

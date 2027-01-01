/* Mouse for the test session (see ../test-session.sh): pointer to X Y | click | rclick | down | up | wheel N | hwheel N | wait MS | shot FILE */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <wayland-client.h>
#include "pointer.h"
static struct zwlr_virtual_pointer_manager_v1 *m;
static void g(void*d,struct wl_registry*r,uint32_t n,const char*i,uint32_t v){if(!strcmp(i,"zwlr_virtual_pointer_manager_v1"))m=wl_registry_bind(r,n,&zwlr_virtual_pointer_manager_v1_interface,1);}
static void gr(void*d,struct wl_registry*r,uint32_t n){}
static uint32_t now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1000+t.tv_nsec/1000000;}
int main(int c,char**a){ if(!getenv("BEZEL_TEST"))return 1; /* never the real session */
 struct wl_display*d=wl_display_connect(getenv("WAYLAND_DISPLAY"));if(!d)return 1;
 struct wl_registry*r=wl_display_get_registry(d);static const struct wl_registry_listener l={g,gr};wl_registry_add_listener(r,&l,0);wl_display_roundtrip(d);if(!m)return 2;
 struct zwlr_virtual_pointer_v1*p=zwlr_virtual_pointer_manager_v1_create_virtual_pointer(m,0);
 int x=960,y=700;
 for(int i=1;i<c;i++){
  if(!strcmp(a[i],"to")){int X=atoi(a[++i]),Y=atoi(a[++i]);for(int s=1;s<=12;s++){zwlr_virtual_pointer_v1_motion_absolute(p,now(),x+(X-x)*s/12,y+(Y-y)*s/12,1920,1080);zwlr_virtual_pointer_v1_frame(p);wl_display_roundtrip(d);usleep(20000);}x=X;y=Y;}
  else if(!strcmp(a[i],"jump")){x=atoi(a[++i]);y=atoi(a[++i]);zwlr_virtual_pointer_v1_motion_absolute(p,now(),x,y,1920,1080);zwlr_virtual_pointer_v1_frame(p);wl_display_roundtrip(d);usleep(8000);continue;}   /* one step, 8 ms: for fast movements */
  else if(!strcmp(a[i],"click")||!strcmp(a[i],"rclick")){int b=a[i][0]=='r'?0x111:0x110;zwlr_virtual_pointer_v1_button(p,now(),b,1);zwlr_virtual_pointer_v1_frame(p);wl_display_roundtrip(d);usleep(70000);zwlr_virtual_pointer_v1_button(p,now(),b,0);zwlr_virtual_pointer_v1_frame(p);}
  else if(!strcmp(a[i],"down")||!strcmp(a[i],"up")){zwlr_virtual_pointer_v1_button(p,now(),0x110,a[i][0]=='d');zwlr_virtual_pointer_v1_frame(p);}
  else if(!strcmp(a[i],"wheel")){int n=atoi(a[++i]);zwlr_virtual_pointer_v1_axis_source(p,0);zwlr_virtual_pointer_v1_axis_discrete(p,now(),0,wl_fixed_from_int(15*n),n);zwlr_virtual_pointer_v1_frame(p);}
  else if(!strcmp(a[i],"hwheel")){int n=atoi(a[++i]);for(int k=0;k<n;k++){zwlr_virtual_pointer_v1_axis_source(p,2);zwlr_virtual_pointer_v1_axis(p,now(),1,wl_fixed_from_double(-25));zwlr_virtual_pointer_v1_frame(p);wl_display_roundtrip(d);usleep(25000);}}
  else if(!strcmp(a[i],"wait")){wl_display_flush(d);usleep(atoi(a[++i])*1000);}
  else if(!strcmp(a[i],"shot")){wl_display_roundtrip(d);char b[200];snprintf(b,200,"timeout 8 grim -t png %s.png",a[++i]);system(b);}
  wl_display_roundtrip(d);usleep(60000);
 } usleep(150000);return 0;}

shader_type spatial;
uniform vec4 base_color : source_color = vec4(0.7,0.5,0.3,1.0);
uniform int surface_kind = 0;
varying vec3 local_pos;
varying vec3 world_pos;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void vertex(){local_pos=VERTEX;world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec3 c=base_color.rgb;
 float detail=0.0;
 if(surface_kind==0){
  float grain=sin(local_pos.x*24.0+sin(local_pos.z*4.0)*1.7+sin(local_pos.y*9.0));
  float seams=1.0-smoothstep(0.012,0.028,abs(fract((local_pos.y+0.7)*3.0)-0.5));
  detail=grain*0.055-seams*0.18;
 } else if(surface_kind==1){
  vec2 p=vec2(local_pos.x+local_pos.z,local_pos.y)*vec2(1.5,2.7);
  p.x+=floor(p.y)*0.5;
  vec2 edge=min(fract(p),1.0-fract(p));
  float mortar=1.0-smoothstep(0.02,0.045,min(edge.x,edge.y));
  detail=(hash(floor(p))-0.5)*0.12-mortar*0.19;
 } else if(surface_kind==2){
  vec2 p=vec2(local_pos.x+local_pos.z,local_pos.y)*vec2(4.0,3.0);
  float tile=1.0-smoothstep(0.025,0.07,min(fract(p.x),fract(p.y)));
  detail=-tile*0.16+sin(p.x*6.28)*0.035;
 } else if(surface_kind==3){
  detail=(hash(floor(world_pos.xz*18.0))-0.5)*0.045+sin(world_pos.x*3.0+sin(world_pos.z*1.5))*0.015;
 } else {
  detail=(hash(floor(world_pos.xz*12.0))-0.5)*0.09;
 }
 ALBEDO=clamp(c*(1.0+detail),vec3(0.0),vec3(1.0));
 ROUGHNESS=surface_kind==1?0.82:0.95;
}

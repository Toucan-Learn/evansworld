shader_type spatial;
render_mode cull_disabled;
varying vec3 world_pos;
void vertex(){
 VERTEX.y+=sin(VERTEX.x*0.2+TIME*0.8)*0.10+cos(VERTEX.z*0.32-TIME)*0.07;
 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 float ripple=sin(world_pos.x*1.8+sin(world_pos.z*0.7+TIME))*sin(world_pos.z*2.2-TIME*1.2);
 vec3 deep=vec3(0.025,0.25,0.38);
 vec3 light=vec3(0.06,0.49,0.57);
 float shore=1.0-smoothstep(17.0,48.0,length(world_pos.xz));
 ALBEDO=mix(deep,light,shore)+ripple*0.025;
 NORMAL=normalize(NORMAL+vec3(cos(world_pos.x*1.8+TIME)*0.07,0.0,sin(world_pos.z*2.2-TIME)*0.07));
 ROUGHNESS=0.24;
 SPECULAR=0.8;
}

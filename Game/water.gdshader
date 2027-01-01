shader_type spatial;
render_mode unshaded;
uniform vec3 deep:source_color;
uniform vec3 tint:source_color;
uniform float t;
varying vec2 p;
void vertex(){
 p=VERTEX.xz;
 VERTEX.y+=.09*sin(t*1.3+p.y*.88)+.05*cos(p.x*1.3+t*.67);
}
void fragment(){
 vec2 q=p*vec2(.86,2.73);
 float v=sin(q.y+.45*sin(q.x+t)+t*1.4)+.38*sin(2.4*q.x-q.y+t*.67)+.4*cos(q.y*2.1-.34*q.x-t);
 float a=.5+.22*sin(p.x*.38+t*.36)+.16*cos(p.y*.73+t*.48)+.06*v;
 vec3 water=mix(deep,tint,a);
 float ripple=smoothstep(1.26,1.29,v);
 ALBEDO=mix(water,vec3(.9,1.,1.),ripple*.66);
}

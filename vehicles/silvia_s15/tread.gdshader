shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_color : source_color = vec4(1.);
uniform sampler2D base_map : source_color, hint_default_white, repeat_enable;
uniform float metal = 0.;
uniform float rough = .8;
uniform float spec = .5;
uniform float bead = .212;
uniform bool corner = false;
// World normal and signed distance from the rolling hub to a Jolt tangent.
// The tire mesh rotates, so an object-space contact would rotate with it.
uniform vec4 contact_plane = vec4(0.,1.,0.,1.);

void vertex() {
	vec3 n = transpose(mat3(MODEL_MATRIX)) * contact_plane.xyz;
	float rubber = smoothstep(bead, bead + .006, length(VERTEX.yz));
	// At a sharp curb, let the shoulder bend around both faces. A single
	// tangent plane would cut the whole lower quadrant flat.
	float relief = 0.;
	float lateral = 0.;
	if (corner) {
		vec3 world = contact_plane.xyz;
		float side = max(.001,length(world.xz));
		vec3 tangent = vec3(-world.x*world.y/side,side,-world.z*world.y/side);
		float distance_along = dot(tangent,mat3(MODEL_MATRIX)*VERTEX);
		lateral = distance_along;
		float slope = distance_along>0.?side/world.y:world.y/side;
		relief = .87 * min(1.8,slope) * (sqrt(distance_along*distance_along+.001024)-.032);
	}
	// Leave rubber outside the circular bead even in a severe impact.
	float guard = bead + .002;
	float limit = max(contact_plane.w + relief,sqrt(max(0.,guard*guard-lateral*lateral)));
	float height = dot(n, VERTEX) + limit;
	float depth = max(.316 - contact_plane.w, 0.);
	// Some sidewall volume moves out as the tread is compressed. Clamp
	// against the tangent after bulging. The metal wheel stays rigid.
	float flex = rubber * (1. - smoothstep(.0,.052,height));
	VERTEX.x += clamp(VERTEX.x*10.,-1.,1.) * flex * min(.006,depth*.095);
	float penetration = max(0.,-dot(n,VERTEX)-limit);
	VERTEX += n * (rubber * penetration);
	NORMAL = normalize(mix(NORMAL,-n, .47 * smoothstep(.0,.014,penetration) * rubber));
}
void fragment() {
	ALBEDO = base_color.rgb * texture(base_map, UV).rgb;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
}

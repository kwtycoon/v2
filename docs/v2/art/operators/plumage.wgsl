// A mallard's crown can look nearly black from one direction and green
// from another. Shift the short wavelengths along the vane, using both
// the geometry of each tract and the individual barbs in the normal map.
// No separate lighting pass. Portraits and the station use the same inputs.
#import bevy_pbr::pbr_fragment::pbr_input_from_standard_material
#ifdef PREPASS_PIPELINE
#import bevy_pbr::{pbr_deferred_functions::deferred_output, prepass_io::{VertexOutput, FragmentOutput}}
#else
#import bevy_pbr::{
    forward_io::{VertexOutput, FragmentOutput},
    pbr_functions::{apply_pbr_lighting, main_pass_post_lighting_processing},
}
#endif

@group(#{MATERIAL_BIND_GROUP}) @binding(100) var<uniform> response: vec4<f32>;

@fragment
fn fragment(in: VertexOutput, @builtin(front_facing) front: bool) -> FragmentOutput {
    var pbr = pbr_input_from_standard_material(in, front);
    let normal = normalize(mix(pbr.world_normal, pbr.N, 0.68));
    let viewing = abs(dot(normal, pbr.V));
    // The tangent frame runs across the shaft. The perpendicular follows
    // the barbs towards the rounded end, including on the back of the neck.
    var angle = viewing;
#ifdef VERTEX_TANGENTS
    let lay = cross(pbr.world_normal, in.world_tangent.xyz) * in.world_tangent.w;
    angle = clamp(viewing + 0.19 * dot(lay, pbr.V), 0.0, 1.0);
#endif
    let green = smoothstep(0.19, 0.78, angle);
    let blue = vec3(0.76, 0.65, 1.32);
    let hue = mix(blue, response.rgb, green);
    let sheen = smoothstep(0.14, 0.63, angle) * (1.0-smoothstep(0.84, 1.0, angle));
    let layer = hue * (0.88 + 0.47 * sheen);
    let pigment = pbr.material.base_color;
    pbr.material.base_color = vec4(pigment.rgb * mix(vec3(1.0), layer, response.w), pigment.a);
    pbr.material.reflectance *= mix(vec3(0.92), hue, 0.43 * sheen);
#ifdef PREPASS_PIPELINE
    return deferred_output(in, pbr);
#else
    var out: FragmentOutput;
    out.color = main_pass_post_lighting_processing(pbr, apply_pbr_lighting(pbr));
    return out;
#endif
}

shader_type canvas_item;
uniform bool dressing = false;
uniform bool custom_doll=false;
uniform bool female = true;
uniform bool work = false;
uniform vec3 upper : source_color;
uniform vec3 lower : source_color;
uniform bool dye_top = false;
uniform bool dye_bottom = false;

// Sample a clean sliver of the very same paper, inside the illustrated borders.
float fold_coord(float a,float size) {
	return abs(mod(a,2.0*size)-size);
}
void fragment() {
	vec2 dim = vec2(1448.,1086.);
	vec2 p = UV*dim;
	vec3 original=texture(TEXTURE,UV).rgb;
	vec3 result=original;
	bool empty_left = dressing && !female && p.x>221. && p.x<676. && p.y>241. && p.y<952.;
	bool empty_right = dressing && female && p.x>758. && p.x<1210. && (p.y>260. || (p.x>807. && p.x<1170. && p.y>240.)) && p.y<950.;
	bool erase_tick = !female && p.x>567. && p.x<665. && p.y>241. && p.y<350.;
	if (custom_doll && !female && p.x>798. && p.x<1152. && p.y>242. && p.y<884.) {
        result=texture(TEXTURE,vec2(762.+fold_coord(p.x,32.),364.+fold_coord(p.y,350.))/dim).rgb;
    } else if (custom_doll && female && p.x>251. && p.x<667. && p.y>245. && p.y<884.) {
		result=texture(TEXTURE,vec2(223.+fold_coord(p.x,32.),364.+fold_coord(p.y,350.))/dim).rgb;
	} else if (empty_left || empty_right || erase_tick) {
		vec2 paper = vec2((empty_right ? 762. : 222.) + fold_coord(p.x,32.), 364.+fold_coord(p.y,350.));
		result=texture(TEXTURE,paper/dim).rgb;
	} else if(dressing && (dye_top || dye_bottom)) {
		float r=original.r,g=original.g,b=original.b;
		bool blouse = female && p.x>330. && p.x<590. && p.y>411. && p.y<(work?551.:585.);
		bool shirt = !female && p.x>830. && p.x<1136. && p.y>391. && p.y<(work ? (p.x<987.?597.:594.-(p.x-987.)*.27) : 646.);
		bool skirt = female && !work && p.y>581. && (p.y>604. || p.x>410.) && p.y<799. && p.x>300. && p.x<605.;
		bool pants = female ? (work && p.y>=551. && p.y<838. && p.x>364. && p.x<550.) :
			(p.x>870. && p.x<1082. && p.y<847. && p.y>(work?(p.x<987.?597.:594.-(p.x-987.)*.27):548.));
		bool olive = r-g<.128 && g-b>.021 && r<.68;
		bool red = r-g>.105 && abs(g-b)<.095 && g<.43;
		bool brown = r-g>.12 && g-b>.065 && g<.535;
		bool top = (blouse && olive) || (shirt && (work?red:brown));
		bool bottom = (skirt && red) || (pants && ((!female && work)?red:olive));
		if((top && dye_top) || (bottom && dye_bottom)){
			vec3 dye = top ? upper : lower;
			float value=max(r,max(b,g));
			float base=top ? (female?.40:(work?.52:.65)) : (skirt?.47:(female?.40:(work?.48:.245)));
			result=mix(original,dye*clamp(value/base,.36,1.38),smoothstep(.15,.26,value));
		}
	}
	COLOR=vec4(result,1.);
}

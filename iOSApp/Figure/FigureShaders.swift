/// Compiled on the device when first needed: Xcode ships the Metal compiler for `.metal` files as a separate download.
enum FigureShaders {
    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct Frame {
        float4x4 camera;
        float4 eye;
        float4 key;
        // how closed the left and the right hand is, -1 for the mirrored body, opacity
        float4 grip;
    };

    struct BodyPoint {
        float4 position [[position]];
        float3 place;
        float3 normal;
        float2 uv;
    };

    // Dual quaternion skinning; `fist` is the same body with closed hands.
    vertex BodyPoint bodyVertex(uint i [[vertex_id]],
                                const device short4 *open [[buffer(0)]], const device short4 *fist [[buffer(1)]],
                                const device char4 *openNormal [[buffer(2)]], const device char4 *fistNormal [[buffer(3)]],
                                const device uchar4 *bones [[buffer(4)]], const device uchar4 *weights [[buffer(5)]],
                                const device ushort2 *uv [[buffer(6)]], constant float4 *dq [[buffer(7)]],
                                constant Frame &frame [[buffer(8)]]) {
        float4 a = float4(0), b = float4(0);
        float4 first = dq[int(bones[i].x) * 2];
        for (int k = 0; k < 4; k++) {
            int bone = int(bones[i][k]);
            float w = float(weights[i][k]) / 255.0;
            float4 q = dq[bone * 2];
            if (dot(q, first) < 0) { w = -w; }
            a += w * q;
            b += w * dq[bone * 2 + 1];
        }
        float len = max(length(a), 1e-6);
        a /= len;
        b /= len;
        float3 rest = float3(open[i].xyz) / 3000.0;
        float g = rest.x > 0 ? frame.grip.x : frame.grip.y;
        float3 p = mix(rest, float3(fist[i].xyz) / 3000.0, g);
        float3 n = mix(float3(openNormal[i].xyz), float3(fistNormal[i].xyz), g) / 127.0;
        p += 2.0 * cross(a.xyz, cross(a.xyz, p) + a.w * p);
        p += 2.0 * (a.w * b.xyz - b.w * a.xyz + cross(a.xyz, b.xyz));
        n += 2.0 * cross(a.xyz, cross(a.xyz, n) + a.w * n);
        p.x *= frame.grip.z;
        n.x *= frame.grip.z;
        BodyPoint out;
        out.position = frame.camera * float4(p, 1);
        out.place = p;
        out.normal = n;
        out.uv = float2(uv[i]) / 65535.0;
        return out;
    }

    // The red channel of the map says which muscle a point belongs to, so borders are blended by colour, not by number.
    static float3 muscle(texture2d<float> map, constant float4 *palette, float2 p) {
        int2 size = int2(map.get_width(), map.get_height());
        int2 at = clamp(int2(p), int2(0), size - 1);
        int id = int(map.read(uint2(at)).r * 255.0 + 0.5);
        return palette[min(id, 32)].rgb;
    }

    fragment float4 bodyFragment(BodyPoint in [[stage_in]], constant float4 *palette [[buffer(0)]],
                                 constant Frame &frame [[buffer(1)]], texture2d<float> map [[texture(0)]]) {
        constexpr sampler smooth(filter::linear, mip_filter::linear, address::clamp_to_edge, max_anisotropy(8));
        float2 q = in.uv * float(map.get_width()) - 0.5, f = fract(q), o = floor(q);
        float3 c = mix(mix(muscle(map, palette, o), muscle(map, palette, o + float2(1, 0)), f.x),
                       mix(muscle(map, palette, o + float2(0, 1)), muscle(map, palette, o + float2(1, 1)), f.x), f.y);
        float4 t = map.sample(smooth, in.uv);
        float cover = smoothstep(0.15, 0.85, t.b), h = t.a - 0.5;
        c = mix(palette[32].rgb, c, cover) * (1.0 - 0.58 * t.g) * (1.0 + 0.75 * h * cover);

        float3 n = normalize(in.normal), v = normalize(frame.eye.xyz - in.place);
        float3 sx = dfdx(in.place), sy = dfdy(in.place), r1 = cross(sy, n), r2 = cross(n, sx);
        float det = dot(sx, r1);
        n = normalize(abs(det) * n - 0.022 * sign(det) * (dfdx(h) * r1 + dfdy(h) * r2));

        float3 l = normalize(frame.key.xyz);
        float d = max(0.0, dot(n, l)), up = n.y * 0.5 + 0.5, rim = pow(1.0 - max(0.0, dot(n, v)), 3.0);
        float shine = pow(max(0.0, dot(n, normalize(l + v))), 22.0);
        float3 z = c * (0.36 + 0.32 * up) + c * d * 0.86 + 0.10 * shine * (0.35 + cover) + float3(0.6, 0.62, 0.55) * rim * 0.30;
        return float4(pow(z, float3(1.0 / 2.2)), 1) * frame.grip.w;
    }

    struct KitPoint {
        float4 position [[position]];
        float3 place;
        float3 normal;
    };

    struct KitVertex {
        float4 place;
        float4 normal;
    };

    vertex KitPoint kitVertex(uint i [[vertex_id]], const device KitVertex *mesh [[buffer(0)]],
                              constant float4x4 &model [[buffer(1)]], constant Frame &frame [[buffer(8)]]) {
        float4 p = model * mesh[i].place;
        // The normal goes by the inverse stretch of each axis; the axes of `model` are at right angles.
        float3 n = mesh[i].normal.xyz;
        float3 turned = model[0].xyz * n.x / dot(model[0].xyz, model[0].xyz) + model[1].xyz * n.y / dot(model[1].xyz, model[1].xyz)
            + model[2].xyz * n.z / dot(model[2].xyz, model[2].xyz);
        p.x *= frame.grip.z;
        turned.x *= frame.grip.z;
        KitPoint out;
        out.position = frame.camera * p;
        out.place = p.xyz;
        out.normal = turned;
        return out;
    }

    fragment float4 kitFragment(KitPoint in [[stage_in]], constant float4 &colour [[buffer(0)]], constant Frame &frame [[buffer(1)]]) {
        float3 n = normalize(in.normal), v = normalize(frame.eye.xyz - in.place), l = normalize(frame.key.xyz);
        float d = max(0.0, dot(n, l)), up = n.y * 0.5 + 0.5, shine = pow(max(0.0, dot(n, normalize(l + v))), 40.0);
        float3 z = colour.rgb * (0.42 + 0.34 * up + 0.62 * d) + 0.12 * shine;
        return float4(pow(z, float3(1.0 / 2.2)), 1) * colour.a;
    }

    struct ShadePoint {
        float4 position [[position]];
        float2 at;
    };

    // A soft round shade on the floor. centre x z, half sizes x z
    vertex ShadePoint shadeVertex(uint i [[vertex_id]], constant float4 &spot [[buffer(0)]], constant Frame &frame [[buffer(8)]]) {
        float2 at = float2(i & 1 ? 1 : -1, i & 2 ? 1 : -1);
        ShadePoint out;
        out.position = frame.camera * float4((spot.x + at.x * spot.z) * frame.grip.z, -8.16, spot.y + at.y * spot.w, 1);
        out.at = at;
        return out;
    }

    fragment float4 shadeFragment(ShadePoint in [[stage_in]]) {
        return float4(0, 0, 0, 0.26 * smoothstep(0.0, 0.9, 1.0 - length(in.at)));
    }
    """
}

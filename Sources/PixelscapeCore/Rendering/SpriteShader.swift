enum SpriteShader {
    static let vertexFunction = "spriteVertex"
    static let fragmentFunction = "spriteFragment"

    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct SpriteUniforms {
        float4x4 transform;
        float opacity;
    };

    struct SpriteVertex {
        float4 position [[position]];
        float2 textureCoordinate;
    };

    constant float2 unitQuad[6] = {
        float2(1, 0), float2(1, 1), float2(0, 1),
        float2(1, 0), float2(0, 1), float2(0, 0)
    };

    vertex SpriteVertex spriteVertex(uint vertexID [[vertex_id]],
                                     constant SpriteUniforms &uniforms [[buffer(0)]]) {
        float2 corner = unitQuad[vertexID];
        SpriteVertex out;
        out.position = uniforms.transform * float4(corner, 0.0, 1.0);
        out.textureCoordinate = float2(corner.x, 1.0 - corner.y);
        return out;
    }

    fragment float4 spriteFragment(SpriteVertex in [[stage_in]],
                                   texture2d<float> texture [[texture(0)]],
                                   constant SpriteUniforms &uniforms [[buffer(0)]]) {
        constexpr sampler nearestSampler(filter::nearest, address::clamp_to_edge);
        return texture.sample(nearestSampler, in.textureCoordinate) * uniforms.opacity;
    }
    """
}

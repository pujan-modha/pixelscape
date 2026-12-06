import simd

extension simd_float4x4 {
    init(translationX x: Double, y: Double) {
        self = matrix_identity_float4x4
        columns.3 = SIMD4(Float(x), Float(y), 0, 1)
    }

    init(scaleX x: Double, y: Double) {
        self.init(diagonal: SIMD4(Float(x), Float(y), 1, 1))
    }

    init(rotationDegrees degrees: Double) {
        let radians = Float(degrees * .pi / 180)
        let cosine = cos(radians)
        let sine = sin(radians)
        self.init(columns: (
            SIMD4(cosine, sine, 0, 0),
            SIMD4(-sine, cosine, 0, 0),
            SIMD4(0, 0, 1, 0),
            SIMD4(0, 0, 0, 1)
        ))
    }

    init(orthographicWidth width: Double, height: Double) {
        self.init(columns: (
            SIMD4(Float(2 / width), 0, 0, 0),
            SIMD4(0, Float(2 / height), 0, 0),
            SIMD4(0, 0, 1, 0),
            SIMD4(-1, -1, 0, 1)
        ))
    }
}

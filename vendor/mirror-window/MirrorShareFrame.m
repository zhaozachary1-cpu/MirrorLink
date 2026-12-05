// Copyright MirrorLink contributors. SPDX-License-Identifier: Apache-2.0
#import "MirrorShareFrame.h"
#import <ImageIO/ImageIO.h>
#include <libavutil/pixfmt.h>

NSData *MLShareJPEG(CIContext *context, const AVFrame *frame, unsigned orientation) {
    if (frame->format != AV_PIX_FMT_YUV420P || frame->width <= 0 || frame->height <= 0 ||
        !frame->data[0] || !frame->data[1] || !frame->data[2]) return nil;
    size_t w = frame->width, h = frame->height;
    CVPixelBufferRef pixels = NULL;
    OSType type = frame->color_range == AVCOL_RANGE_JPEG ? kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
                                                         : kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange;
    NSDictionary *attributes = @{(id)kCVPixelBufferIOSurfacePropertiesKey: @{}};
    if (CVPixelBufferCreate(NULL, w, h, type, (__bridge CFDictionaryRef)attributes, &pixels) != kCVReturnSuccess) return nil;
    if (CVPixelBufferLockBaseAddress(pixels, 0) != kCVReturnSuccess) { CVPixelBufferRelease(pixels); return nil; }
    uint8_t *y = CVPixelBufferGetBaseAddressOfPlane(pixels, 0);
    size_t yStride = CVPixelBufferGetBytesPerRowOfPlane(pixels, 0);
    for (size_t row = 0; row < h; row++)
        memcpy(y + row * yStride, frame->data[0] + (ptrdiff_t)row * frame->linesize[0], w);
    uint8_t *uv = CVPixelBufferGetBaseAddressOfPlane(pixels, 1);
    size_t uvStride = CVPixelBufferGetBytesPerRowOfPlane(pixels, 1);
    for (size_t row = 0; row < (h + 1) / 2; row++) {
        const uint8_t *u = frame->data[1] + (ptrdiff_t)row * frame->linesize[1];
        const uint8_t *v = frame->data[2] + (ptrdiff_t)row * frame->linesize[2];
        uint8_t *out = uv + row * uvStride;
        for (size_t col = 0; col < (w + 1) / 2; col++) { out[2 * col] = u[col]; out[2 * col + 1] = v[col]; }
    }
    CVPixelBufferUnlockBaseAddress(pixels, 0);
    CFStringRef matrix = frame->colorspace == AVCOL_SPC_BT470BG || frame->colorspace == AVCOL_SPC_SMPTE170M
        ? kCVImageBufferYCbCrMatrix_ITU_R_601_4 : kCVImageBufferYCbCrMatrix_ITU_R_709_2;
    CVBufferSetAttachment(pixels, kCVImageBufferYCbCrMatrixKey, matrix, kCVAttachmentMode_ShouldPropagate);
    CIImage *image = [CIImage imageWithCVPixelBuffer:pixels];
    // scrcpy orientations are clockwise rotations, optionally after a horizontal flip.
    const CGImagePropertyOrientation orientations[] = {
        kCGImagePropertyOrientationUp, kCGImagePropertyOrientationRight, kCGImagePropertyOrientationDown, kCGImagePropertyOrientationLeft,
        kCGImagePropertyOrientationUpMirrored, kCGImagePropertyOrientationRightMirrored, kCGImagePropertyOrientationDownMirrored, kCGImagePropertyOrientationLeftMirrored
    };
    image = [image imageByApplyingCGOrientation:orientations[orientation & 7]];
    CGFloat scale = MIN(1., 1280. / MAX(w, h));
    image = [image imageByApplyingTransform:CGAffineTransformMakeScale(scale, scale)];
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    NSData *jpeg = [context JPEGRepresentationOfImage:image colorSpace:space
        options:@{(CIImageRepresentationOption)kCGImageDestinationLossyCompressionQuality: @0.72}];
    CGColorSpaceRelease(space);
    CVPixelBufferRelease(pixels);
    return jpeg;
}

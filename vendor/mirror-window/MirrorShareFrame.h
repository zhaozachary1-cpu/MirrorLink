// Copyright MirrorLink contributors. SPDX-License-Identifier: Apache-2.0
#import <CoreImage/CoreImage.h>
#include <libavutil/frame.h>

NSData *MLShareJPEG(CIContext *context, const AVFrame *frame, unsigned orientation);

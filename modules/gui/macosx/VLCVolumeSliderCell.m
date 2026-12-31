/*****************************************************************************
 * VLCVolumeSliderCell.m
 *****************************************************************************
 * Copyright (C) 2017 VLC authors and VideoLAN
 * $Id$
 *
 * Authors: Marvin Scholz <epirat07 at gmail dot com>
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston MA 02110-1301, USA.
 *****************************************************************************/

#import "VLCVolumeSliderCell.h"
#import "CompatibilityFixes.h"
#import "NSGradient+VLCAdditions.h"
#import "VLCModernTheme.h"

@interface VLCVolumeSliderCell () {
    BOOL _isRTL;
    BOOL _darkStyle;
}
@end

@implementation VLCVolumeSliderCell

- (instancetype)init
{
    self = [super init];
    if (self) {
        [self setSliderStyleLight];
        _isRTL = ([self userInterfaceLayoutDirection] == NSUserInterfaceLayoutDirectionRightToLeft);
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super initWithCoder:coder];
    if (self) {
        [self setSliderStyleLight];
        _isRTL = ([self userInterfaceLayoutDirection] == NSUserInterfaceLayoutDirectionRightToLeft);
    }
    return self;
}

- (void)setSliderStyleLight
{
    _darkStyle = NO;

    _gradientColor = [NSColor colorWithCalibratedWhite:0.0 alpha:0.13];
    _gradientColor2 = [NSColor colorWithCalibratedWhite:0.0 alpha:0.13];
    _trackStrokeColor = [NSColor clearColor];
    _filledTrackColor = [NSColor colorWithCalibratedWhite:0.0 alpha:0.68];
    _knobFillColor = [NSColor whiteColor];
    _activeKnobFillColor = [NSColor whiteColor];
    _shadowColor = [NSColor colorWithCalibratedWhite:0.0 alpha:0.35];
    _knobStrokeColor = [NSColor colorWithCalibratedWhite:0.0 alpha:0.16];
    _knobGradient = nil;

    _trackGradient = [[NSGradient alloc] initWithStartingColor:_gradientColor endingColor:_gradientColor2];

    _knobShadow = [[NSShadow alloc] init];
    _knobShadow.shadowColor = _shadowColor;
    _knobShadow.shadowOffset = NSMakeSize(0, 0);
    _knobShadow.shadowBlurRadius = 3.0;

    [self setDefaultTickMarkColor:[NSColor colorWithCalibratedWhite:0.0 alpha:0.28]];
}

- (void)setSliderStyleDark
{
    _darkStyle = YES;

    _gradientColor = [NSColor colorWithCalibratedWhite:1.0 alpha:0.16];
    _gradientColor2 = [NSColor colorWithCalibratedWhite:1.0 alpha:0.16];
    _trackStrokeColor = [NSColor clearColor];
    _filledTrackColor = [NSColor colorWithCalibratedWhite:1.0 alpha:0.84];
    _knobFillColor = [NSColor whiteColor];
    _activeKnobFillColor = [NSColor whiteColor];
    _shadowColor = [NSColor colorWithCalibratedWhite:0.0 alpha:0.42];
    _knobStrokeColor = [NSColor colorWithCalibratedWhite:1.0 alpha:0.25];
    _knobGradient = nil;

    _trackGradient = [[NSGradient alloc] initWithStartingColor:_gradientColor endingColor:_gradientColor2];

    _knobShadow = [[NSShadow alloc] init];
    _knobShadow.shadowColor = _shadowColor;
    _knobShadow.shadowOffset = NSMakeSize(0, 0);
    _knobShadow.shadowBlurRadius = 3.0;

    [self setDefaultTickMarkColor:[NSColor colorWithCalibratedWhite:1.0 alpha:0.35]];
}

- (void)drawDefaultTickMarkWithFrame:(NSRect)rect
{
    NSRect controlBounds = self.controlView.bounds;
    CGFloat notchW = 1.5;
    CGFloat notchH = 8.0;
    NSRect notchRect = NSMakeRect(NSMidX(rect) - notchW / 2.0,
                                  NSMidY(controlBounds) - notchH / 2.0,
                                  notchW,
                                  notchH);
    NSBezierPath *notch = [NSBezierPath bezierPathWithRoundedRect:notchRect xRadius:0.75 yRadius:0.75];
    [[self defaultTickMarkColor] setFill];
    [notch fill];
}

- (void)drawKnob:(NSRect)knobRect
{
    CGFloat diameter = self.isHighlighted ? 12.0 : 11.0;
    NSRect controlBounds = self.controlView.bounds;
    NSRect thumbRect = NSMakeRect(NSMidX(knobRect) - diameter / 2.0,
                                  NSMidY(controlBounds) - diameter / 2.0,
                                  diameter,
                                  diameter);
    NSBezierPath *knobPath = [NSBezierPath bezierPathWithOvalInRect:thumbRect];

    [NSGraphicsContext saveGraphicsState];
    [_knobShadow set];
    [_knobFillColor setFill];
    [knobPath fill];
    [NSGraphicsContext restoreGraphicsState];

    [_knobStrokeColor setStroke];
    knobPath.lineWidth = 0.5;
    [knobPath stroke];
}

- (void)drawBarInside:(NSRect)rect flipped:(BOOL)flipped
{
    CGFloat trackHeight = 4.0;
    CGFloat horizontalInset = 2.0;
    NSRect controlBounds = self.controlView.bounds;
    NSRect trackRect = NSMakeRect(rect.origin.x + horizontalInset,
                                  NSMidY(controlBounds) - trackHeight / 2.0,
                                  MAX(0.0, rect.size.width - horizontalInset * 2.0),
                                  trackHeight);
    CGFloat radius = trackHeight / 2.0;
    NSBezierPath *emptyTrackPath = [NSBezierPath bezierPathWithRoundedRect:trackRect
                                                                   xRadius:radius
                                                                   yRadius:radius];

    [_gradientColor setFill];
    [emptyTrackPath fill];

    NSRect knobRect = [self knobRectFlipped:flipped];
    CGFloat knobCenter = NSMidX(knobRect);

    BOOL isBoosted = (self.defaultValue != DBL_MAX && self.doubleValue > self.defaultValue + 0.5);
    NSColor *activeFill = isBoosted ? [VLCModernTheme accentColorForDark:_darkStyle] : _filledTrackColor;

    if (_isRTL) {
        CGFloat fillWidth = MAX(0.0, NSMaxX(trackRect) - knobCenter);
        if (fillWidth > 0.5) {
            NSRect fillRect = NSMakeRect(knobCenter, trackRect.origin.y, fillWidth, trackHeight);
            [NSGraphicsContext saveGraphicsState];
            [emptyTrackPath setClip];
            [activeFill setFill];
            NSRectFill(fillRect);
            [NSGraphicsContext restoreGraphicsState];
        }
    } else {
        CGFloat fillWidth = MAX(0.0, MIN(trackRect.size.width, knobCenter - trackRect.origin.x));
        if (fillWidth > 0.5) {
            NSRect fillRect = NSMakeRect(trackRect.origin.x, trackRect.origin.y, fillWidth, trackHeight);
            [NSGraphicsContext saveGraphicsState];
            [emptyTrackPath setClip];
            [activeFill setFill];
            NSRectFill(fillRect);
            [NSGraphicsContext restoreGraphicsState];
        }
    }
}

@end

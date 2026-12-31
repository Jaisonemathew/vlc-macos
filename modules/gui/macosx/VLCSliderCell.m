/*****************************************************************************
 * VLCSliderCell.m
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

#import "VLCSliderCell.h"
#import "CompatibilityFixes.h"
#import "NSGradient+VLCAdditions.h"
#import "VLCModernTheme.h"

@interface VLCSliderCell () {
    NSInteger _animationPosition;
    double _lastTime;
    double _deltaToLastFrame;
    CVDisplayLinkRef _displayLink;
}
@end

@implementation VLCSliderCell

- (instancetype)init
{
    self = [super init];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super initWithCoder:coder];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (void)commonInit
{
    [self setSliderStyleLight];
    _animationWidth = MAX(80, (NSInteger)[[self controlView] bounds].size.width);
    [self initDisplayLink];
}

- (void)setSliderStyleLight
{
    _darkStyle = NO;

    // Color Declarations
    _gradientColor = [NSColor colorWithCalibratedWhite:0.0 alpha:0.13];
    _gradientColor2 = [NSColor colorWithCalibratedWhite:0.0 alpha:0.13];
    _trackStrokeColor = [NSColor clearColor];
    _filledTrackColor = [VLCModernTheme accentColorForDark:NO];
    _knobFillColor = [NSColor whiteColor];
    _activeKnobFillColor = [NSColor whiteColor];
    _shadowColor = [NSColor colorWithCalibratedWhite:0.0 alpha:0.32];
    _knobStrokeColor = [NSColor colorWithCalibratedWhite:0.0 alpha:0.14];

    // Gradient Declarations
    _trackGradient = [[NSGradient alloc] initWithStartingColor:[VLCModernTheme accentGradientStartForDark:NO]
                                                   endingColor:[VLCModernTheme accentGradientEndForDark:NO]];

    // Shadow Declarations
    _knobShadow = [[NSShadow alloc] init];
    _knobShadow.shadowColor = [NSColor colorWithCalibratedWhite:0.0 alpha:0.38];
    _knobShadow.shadowOffset = NSMakeSize(0, 0);
    _knobShadow.shadowBlurRadius = 3.5;

    _highlightBackground = [[VLCModernTheme accentColorForDark:NO] colorWithAlphaComponent:0.25];
    NSColor *highlightAccent = [VLCModernTheme accentGradientStartForDark:NO];
    _highlightGradient = [[NSGradient alloc] initWithColors:@[
                                                              [highlightAccent colorWithAlphaComponent:0.0],
                                                              highlightAccent,
                                                              [highlightAccent colorWithAlphaComponent:0.0]
                                                              ]];
}

- (void)setSliderStyleDark
{
    _darkStyle = YES;

    // Color Declarations
    _gradientColor = [NSColor colorWithCalibratedWhite:1.0 alpha:0.16];
    _gradientColor2 = [NSColor colorWithCalibratedWhite:1.0 alpha:0.16];
    _trackStrokeColor = [NSColor clearColor];
    _filledTrackColor = [VLCModernTheme accentColorForDark:YES];
    _knobFillColor = [NSColor whiteColor];
    _activeKnobFillColor = [NSColor whiteColor];
    _shadowColor = [NSColor colorWithCalibratedWhite:0.0 alpha:0.38];
    _knobStrokeColor = [NSColor colorWithCalibratedWhite:1.0 alpha:0.25];

    // Gradient Declarations
    _trackGradient = [[NSGradient alloc] initWithStartingColor:[VLCModernTheme accentGradientStartForDark:YES]
                                                   endingColor:[VLCModernTheme accentGradientEndForDark:YES]];

    // Shadow Declarations
    _knobShadow = [[NSShadow alloc] init];
    _knobShadow.shadowColor = [NSColor colorWithCalibratedWhite:0.0 alpha:0.38];
    _knobShadow.shadowOffset = NSMakeSize(0, 0);
    _knobShadow.shadowBlurRadius = 3.5;

    _highlightBackground = [[VLCModernTheme accentColorForDark:YES] colorWithAlphaComponent:0.28];
    NSColor *highlightAccent = [VLCModernTheme accentGradientStartForDark:YES];
    _highlightGradient = [[NSGradient alloc] initWithColors:@[
                                                              [highlightAccent colorWithAlphaComponent:0.0],
                                                              highlightAccent,
                                                              [highlightAccent colorWithAlphaComponent:0.0]
                                                              ]];
}

- (void)dealloc
{
    if (_displayLink) {
        CVDisplayLinkStop(_displayLink);
        CVDisplayLinkRelease(_displayLink);
        _displayLink = NULL;
    }
}

static CVReturn DisplayLinkCallback(CVDisplayLinkRef displayLink, const CVTimeStamp *inNow, const CVTimeStamp *inOutputTime, CVOptionFlags flagsIn, CVOptionFlags *flagsOut, void *displayLinkContext)
{
    CVTimeStamp inNowCopy = *inNow;
    dispatch_async(dispatch_get_main_queue(), ^{
        VLCSliderCell *sliderCell = (__bridge VLCSliderCell*)displayLinkContext;
        [sliderCell displayLink:displayLink tickWithTime:&inNowCopy];
    });
    return kCVReturnSuccess;
}

- (void)displayLink:(CVDisplayLinkRef)displayLink tickWithTime:(const CVTimeStamp*)inNow
{
    if (_lastTime == 0) {
        _deltaToLastFrame = 0;
    } else {
        _deltaToLastFrame = (double)(inNow->videoTime - _lastTime) / inNow->videoTimeScale;
    }
    _lastTime = inNow->videoTime;

    [self.controlView setNeedsDisplay:YES];
}

- (void)initDisplayLink
{
    CVReturn ret = CVDisplayLinkCreateWithActiveCGDisplays(&_displayLink);
    if (ret != kCVReturnSuccess) {
        return;
    }
    CVDisplayLinkSetOutputCallback(_displayLink, DisplayLinkCallback, (__bridge void*) self);
}

- (double)myNormalizedDouble
{
    double min = [self minValue];
    double max = [self maxValue];
    double current = [self doubleValue];

    max -= min;
    if (max <= 0.0)
        return 0.0;
    current -= min;

    return MAX(0.0, MIN(1.0, current / max));
}

- (NSRect)knobRectFlipped:(BOOL)flipped
{
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wpartial-availability"
    NSRect barRect = [self barRectFlipped:flipped];
#pragma clang diagnostic pop
    CGFloat knobDiameter = 14.0;
    double val = [self myNormalizedDouble];

    NSRect rect = NSMakeRect(barRect.origin.x + (NSWidth(barRect) - knobDiameter) * val,
                             NSMidY(barRect) - knobDiameter / 2.0,
                             knobDiameter,
                             knobDiameter);
    return [[self controlView] backingAlignedRect:rect options:NSAlignAllEdgesNearest];
}

#pragma mark -
#pragma mark Normal slider drawing

- (void)drawKnob:(NSRect)knobRect
{
    if (_isKnobHidden)
        return;

    CGFloat diameter = (self.hovered || self.isHighlighted) ? 13.0 : 11.0;
    NSRect thumbRect = NSMakeRect(NSMidX(knobRect) - diameter / 2.0,
                                  NSMidY(knobRect) - diameter / 2.0,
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

- (NSRect)barRectFlipped:(BOOL)flipped
{
    return [[self controlView] bounds];
}

- (void)drawBarInside:(NSRect)rect flipped:(BOOL)flipped
{
    CGFloat trackHeight = (self.hovered || self.isHighlighted) ? 6.0 : 4.0;
    CGFloat horizontalInset = 3.0;
    NSRect trackRect = NSMakeRect(rect.origin.x + horizontalInset,
                                  NSMidY(rect) - trackHeight / 2.0,
                                  MAX(0.0, rect.size.width - horizontalInset * 2.0),
                                  trackHeight);
    trackRect = [[self controlView] backingAlignedRect:trackRect options:NSAlignAllEdgesNearest];

    CGFloat radius = trackHeight / 2.0;
    NSBezierPath *emptyTrackPath = [NSBezierPath bezierPathWithRoundedRect:trackRect
                                                                   xRadius:radius
                                                                   yRadius:radius];
    [_gradientColor setFill];
    [emptyTrackPath fill];

    if (_isKnobHidden)
        return;

    NSRect knobRect = [self knobRectFlipped:flipped];
    CGFloat fillWidth = MAX(0.0, MIN(trackRect.size.width, NSMidX(knobRect) - trackRect.origin.x));
    if (fillWidth <= 0.5)
        return;

    NSRect filledRect = NSMakeRect(trackRect.origin.x,
                                   trackRect.origin.y,
                                   fillWidth,
                                   trackRect.size.height);

    [NSGraphicsContext saveGraphicsState];
    [emptyTrackPath setClip];
    [_trackGradient drawInRect:filledRect angle:0.0];
    [NSGraphicsContext restoreGraphicsState];
}

#pragma mark -
#pragma mark Indefinite slider drawing

- (void)drawHighlightInRect:(NSRect)rect
{
    [_highlightGradient drawInRect:rect angle:0];
}

- (void)drawHighlightBackgroundInRect:(NSRect)rect
{
    CGFloat trackHeight = 5.0;
    NSRect trackRect = NSMakeRect(rect.origin.x + 3.0,
                                  NSMidY(rect) - trackHeight / 2.0,
                                  MAX(0.0, rect.size.width - 6.0),
                                  trackHeight);
    NSBezierPath *fullPath = [NSBezierPath bezierPathWithRoundedRect:trackRect
                                                             xRadius:trackHeight / 2.0
                                                             yRadius:trackHeight / 2.0];
    [_highlightBackground setFill];
    [fullPath fill];
}

- (void)drawAnimationInRect:(NSRect)rect
{
    [self drawHighlightBackgroundInRect:rect];

    CGFloat trackHeight = 5.0;
    NSRect trackRect = NSMakeRect(rect.origin.x + 3.0,
                                  NSMidY(rect) - trackHeight / 2.0,
                                  MAX(0.0, rect.size.width - 6.0),
                                  trackHeight);

    CGFloat animW = MAX(60.0, trackRect.size.width * 0.45);
    _animationWidth = (NSInteger)animW;

    [NSGraphicsContext saveGraphicsState];
    NSBezierPath *fullPath = [NSBezierPath bezierPathWithRoundedRect:trackRect
                                                             xRadius:trackHeight / 2.0
                                                             yRadius:trackHeight / 2.0];
    [fullPath setClip];

    NSRect highlightRect = trackRect;
    highlightRect.origin.x = _animationPosition;
    highlightRect.size.width = _animationWidth;

    if (_animationPosition < (trackRect.size.width + _animationWidth)) {
        _animationPosition += (NSInteger)((trackRect.size.width + _animationWidth) * _deltaToLastFrame * 0.85);
    } else {
        _animationPosition = -(_animationWidth);
    }

    [self drawHighlightInRect:highlightRect];
    [NSGraphicsContext restoreGraphicsState];
    _deltaToLastFrame = 0;
}

- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView
{
    if (_indefinite) {
        [self drawAnimationInRect:cellFrame];
        return;
    }

    [super drawWithFrame:cellFrame inView:controlView];
}

#pragma mark -
#pragma mark Animation handling

- (void)beginAnimating
{
    if (!_displayLink)
        return;
    CVReturn err = CVDisplayLinkStart(_displayLink);
    if (err != kCVReturnSuccess) {
        return;
    }
    _animationPosition = -(_animationWidth);
    [self setEnabled:NO];
}

- (void)endAnimating
{
    if (_displayLink)
        CVDisplayLinkStop(_displayLink);
    [self setEnabled:YES];
}

- (void)setIndefinite:(BOOL)indefinite
{
    if (_indefinite == indefinite)
        return;

    if (indefinite)
        [self beginAnimating];
    else
        [self endAnimating];
    _indefinite = indefinite;
}

- (void)setKnobHidden:(BOOL)isKnobHidden
{
    _isKnobHidden = isKnobHidden;
    [self.controlView setNeedsDisplay:YES];
}

@end

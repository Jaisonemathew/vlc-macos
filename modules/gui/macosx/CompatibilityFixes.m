/*****************************************************************************
 * CompatibilityFixes.h: MacOS X interface module
 *****************************************************************************
 * Copyright (C) 2011-2017 VLC authors and VideoLAN
 * $Id$
 *
 * Authors: Felix Paul Kühne <fkuehne -at- videolan -dot- org>
 *          Marvin Scholz <epirat07 -at- gmail -dot- com>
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

#import "CompatibilityFixes.h"
#import "VLCModernTheme.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

/**
 Swaps out the implementation of the method at @c selector in Class @c cls
 with the implementation of that method from the superclass.
 
 @param cls         The class which this selector belongs to
 @param selector    The selector of whom to swap the implementation
 
 @note  The @c cls must be a subclass of another class and both
        must implement the @c selector for this function to work as expected!
 */
void swapoutOverride(Class cls, SEL selector)
{
    Method subclassMeth = class_getInstanceMethod(cls, selector);
    IMP baseImp = class_getMethodImplementation([cls superclass], selector);

    if (subclassMeth && baseImp)
        method_setImplementation(subclassMeth, baseImp);
}

@implementation NSColor (VLCAdditions)

+ (NSColor *)VLCSecondaryLabelColor
{
    SEL secondaryColorSelector = @selector(secondaryLabelColor);
    if ([super respondsToSelector:secondaryColorSelector]) {
        return [super performSelector:secondaryColorSelector];
    } else {
        return [NSColor colorWithCalibratedWhite:NSDarkGray alpha:1.];
    }
}

@end

#ifndef MAC_OS_X_VERSION_10_14

NSString *const NSAppearanceNameDarkAqua = @"NSAppearanceNameDarkAqua";

#endif

#pragma mark - Modern macOS Theme Helpers

static const void *kVLCModernHoverTrackerKey = &kVLCModernHoverTrackerKey;
static const void *kVLCModernPrimaryHoverTrackerKey = &kVLCModernPrimaryHoverTrackerKey;

@interface VLCModernButtonHoverTracker : NSResponder
@property (nonatomic, weak) NSButton *button;
@property (nonatomic, strong) NSTrackingArea *trackingArea;
@property (nonatomic, assign) BOOL dark;
@property (nonatomic, assign) BOOL active;
@property (nonatomic, assign) BOOL hovered;
- (void)attachToButton:(NSButton *)button;
- (void)updateBackgroundAnimated:(BOOL)animated;
@end

@implementation VLCModernButtonHoverTracker

- (void)dealloc
{
    if (_button && _trackingArea) {
        [_button removeTrackingArea:_trackingArea];
    }
}

- (void)attachToButton:(NSButton *)button
{
    if (_button && _trackingArea) {
        [_button removeTrackingArea:_trackingArea];
        _trackingArea = nil;
    }
    _button = button;
    NSTrackingAreaOptions opts = NSTrackingMouseEnteredAndExited |
                                 NSTrackingInVisibleRect |
                                 NSTrackingActiveInActiveApp;
    _trackingArea = [[NSTrackingArea alloc] initWithRect:NSZeroRect
                                                 options:opts
                                                   owner:self
                                                userInfo:nil];
    [button addTrackingArea:_trackingArea];
    [self updateBackgroundAnimated:NO];
}

- (void)mouseEntered:(NSEvent *)event
{
    _hovered = YES;
    [self updateBackgroundAnimated:YES];
}

- (void)mouseExited:(NSEvent *)event
{
    _hovered = NO;
    [self updateBackgroundAnimated:YES];
}

- (void)updateBackgroundAnimated:(BOOL)animated
{
    NSButton *button = _button;
    if (!button || !button.wantsLayer || !button.layer)
        return;

    NSColor *targetColor = nil;
    if (_active) {
        targetColor = [VLCModernTheme accentSoftFillForDark:_dark];
        if (_hovered && button.isEnabled) {
            targetColor = [VLCModernTheme accentColorForDark:_dark];
            targetColor = [targetColor colorWithAlphaComponent:_dark ? 0.28 : 0.22];
        }
    } else if (_hovered && button.isEnabled) {
        targetColor = [VLCModernTheme hoverPillColorForDark:_dark];
    } else {
        targetColor = [NSColor clearColor];
    }

    if (@available(macOS 10.8, *)) {
        if (animated) {
            [CATransaction begin];
            [CATransaction setAnimationDuration:0.12];
            button.layer.backgroundColor = targetColor.CGColor;
            [CATransaction commit];
        } else {
            [CATransaction begin];
            [CATransaction setDisableActions:YES];
            button.layer.backgroundColor = targetColor.CGColor;
            [CATransaction commit];
        }
    }
}

@end

@interface VLCModernPrimaryHoverTracker : NSResponder
@property (nonatomic, weak) NSButton *button;
@property (nonatomic, strong) NSTrackingArea *trackingArea;
- (void)attachToButton:(NSButton *)button;
@end

@implementation VLCModernPrimaryHoverTracker

- (void)dealloc
{
    if (_button && _trackingArea) {
        [_button removeTrackingArea:_trackingArea];
    }
}

- (void)attachToButton:(NSButton *)button
{
    if (_button && _trackingArea) {
        [_button removeTrackingArea:_trackingArea];
        _trackingArea = nil;
    }
    _button = button;
    NSTrackingAreaOptions opts = NSTrackingMouseEnteredAndExited |
                                 NSTrackingInVisibleRect |
                                 NSTrackingActiveInActiveApp;
    _trackingArea = [[NSTrackingArea alloc] initWithRect:NSZeroRect
                                                 options:opts
                                                   owner:self
                                                userInfo:nil];
    [button addTrackingArea:_trackingArea];
}

- (void)mouseEntered:(NSEvent *)event
{
    NSButton *button = _button;
    if (!button)
        return;
    if ([button.cell isKindOfClass:[VLCModernPrimaryButtonCell class]]) {
        ((VLCModernPrimaryButtonCell *)button.cell).hovered = YES;
        [button setNeedsDisplay:YES];
    }
}

- (void)mouseExited:(NSEvent *)event
{
    NSButton *button = _button;
    if (!button)
        return;
    if ([button.cell isKindOfClass:[VLCModernPrimaryButtonCell class]]) {
        ((VLCModernPrimaryButtonCell *)button.cell).hovered = NO;
        [button setNeedsDisplay:YES];
    }
}

@end

@implementation VLCModernPrimaryButtonCell

- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView
{
    [self drawBezelWithFrame:cellFrame inView:controlView];
    [self drawTitle:self.attributedTitle withFrame:cellFrame inView:controlView];
}

- (void)drawBezelWithFrame:(NSRect)frame inView:(NSView *)controlView
{
    NSRect pillRect = NSInsetRect(frame, 0.5, 0.5);
    NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect:pillRect
                                                         xRadius:9.0
                                                         yRadius:9.0];

    NSColor *startColor = nil;
    NSColor *endColor = nil;
    if (!self.isEnabled) {
        startColor = [NSColor colorWithSRGBRed:0.50 green:0.50 blue:0.52 alpha:0.45];
        endColor = [NSColor colorWithSRGBRed:0.42 green:0.42 blue:0.44 alpha:0.45];
    } else if (self.isHighlighted) {
        startColor = [NSColor colorWithSRGBRed:0.90 green:0.37 blue:0.00 alpha:1.0];
        endColor = [NSColor colorWithSRGBRed:0.80 green:0.31 blue:0.00 alpha:1.0];
    } else if (self.hovered) {
        startColor = [NSColor colorWithSRGBRed:1.00 green:0.68 blue:0.28 alpha:1.0];
        endColor = [NSColor colorWithSRGBRed:1.00 green:0.47 blue:0.06 alpha:1.0];
    } else {
        startColor = [VLCModernTheme accentGradientStartForDark:_darkStyle];
        endColor = [VLCModernTheme accentGradientEndForDark:_darkStyle];
    }

    NSGradient *gradient = [[NSGradient alloc] initWithStartingColor:startColor endingColor:endColor];
    [gradient drawInBezierPath:path angle:controlView.isFlipped ? 90.0 : -90.0];

    // Subtle top/inner rim highlight
    [[NSColor colorWithCalibratedWhite:1.0 alpha:self.isHighlighted ? 0.14 : 0.24] setStroke];
    [path setLineWidth:0.75];
    [path stroke];
}

- (NSRect)drawTitle:(NSAttributedString *)title withFrame:(NSRect)frame inView:(NSView *)controlView
{
    NSString *text = self.customTitle ?: (title.string ?: @"");
    NSFont *font = nil;
    if (@available(macOS 10.11, *)) {
        font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightSemibold];
    } else {
        font = [NSFont boldSystemFontOfSize:12.5];
    }
    NSColor *textColor = self.isEnabled ? [NSColor whiteColor]
                                        : [NSColor colorWithCalibratedWhite:1.0 alpha:0.65];

    NSMutableParagraphStyle *paragraph = [[NSMutableParagraphStyle alloc] init];
    paragraph.alignment = NSTextAlignmentCenter;
    paragraph.lineBreakMode = NSLineBreakByTruncatingTail;

    NSDictionary *attrs = @{
        NSFontAttributeName: font,
        NSForegroundColorAttributeName: textColor,
        NSParagraphStyleAttributeName: paragraph
    };

    NSSize textSize = [text sizeWithAttributes:attrs];
    NSRect drawRect = NSMakeRect(frame.origin.x,
                                 NSMidY(frame) - textSize.height / 2.0,
                                 frame.size.width,
                                 textSize.height);
    drawRect = [controlView backingAlignedRect:drawRect options:NSAlignAllEdgesNearest];
    [text drawInRect:drawRect withAttributes:attrs];
    return drawRect;
}

- (NSSize)cellSize
{
    NSSize size = [super cellSize];
    size.width = MAX(size.width + 28.0, 148.0);
    size.height = 32.0;
    return size;
}

- (NSSize)cellSizeForBounds:(NSRect)aRect
{
    NSSize size = [super cellSizeForBounds:aRect];
    size.width = MAX(size.width + 28.0, 148.0);
    size.height = 32.0;
    return size;
}

@end

@implementation VLCModernTheme

+ (BOOL)isDarkAppearance
{
    if (@available(macOS 10.14, *)) {
        NSAppearance *appearance = [NSApplication sharedApplication].effectiveAppearance;
        NSAppearanceName match = [appearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
        return [match isEqualToString:NSAppearanceNameDarkAqua];
    }
    return NO;
}

+ (BOOL)isDarkAppearanceForView:(NSView *)view
{
    if (@available(macOS 10.14, *)) {
        if (view) {
            NSAppearance *appearance = view.effectiveAppearance;
            NSAppearanceName match = [appearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
            return [match isEqualToString:NSAppearanceNameDarkAqua];
        }
    }
    return [self isDarkAppearance];
}

+ (NSColor *)accentColorForDark:(BOOL)dark
{
    if (dark) {
        return [NSColor colorWithSRGBRed:1.00 green:0.541 blue:0.141 alpha:1.0]; // #FF8A24
    }
    return [NSColor colorWithSRGBRed:0.949 green:0.451 blue:0.039 alpha:1.0]; // #F2730A
}

+ (NSColor *)accentGradientStartForDark:(BOOL)dark
{
    if (dark) {
        return [NSColor colorWithSRGBRed:1.00 green:0.639 blue:0.227 alpha:1.0]; // #FFA33A
    }
    return [NSColor colorWithSRGBRed:1.00 green:0.580 blue:0.149 alpha:1.0]; // #FF9426
}

+ (NSColor *)accentGradientEndForDark:(BOOL)dark
{
    if (dark) {
        return [NSColor colorWithSRGBRed:1.00 green:0.420 blue:0.000 alpha:1.0]; // #FF6B00
    }
    return [NSColor colorWithSRGBRed:0.933 green:0.392 blue:0.000 alpha:1.0]; // #EE6400
}

+ (NSColor *)accentSoftFillForDark:(BOOL)dark
{
    if (dark) {
        return [NSColor colorWithSRGBRed:1.00 green:0.541 blue:0.141 alpha:0.18];
    }
    return [NSColor colorWithSRGBRed:0.949 green:0.451 blue:0.039 alpha:0.14];
}

+ (NSColor *)windowBackgroundColorForDark:(BOOL)dark
{
    if (dark) {
        return [NSColor colorWithSRGBRed:0.086 green:0.086 blue:0.098 alpha:1.0]; // #161619
    }
    return [NSColor colorWithSRGBRed:0.961 green:0.961 blue:0.969 alpha:1.0]; // #F5F5F7
}

+ (NSColor *)headerBackgroundColorForDark:(BOOL)dark
{
    if (dark) {
        return [NSColor colorWithSRGBRed:0.106 green:0.106 blue:0.122 alpha:0.94];
    }
    return [NSColor colorWithSRGBRed:0.973 green:0.973 blue:0.980 alpha:0.94];
}

+ (NSColor *)hairlineColorForDark:(BOOL)dark
{
    if (dark) {
        return [NSColor colorWithCalibratedWhite:1.0 alpha:0.09];
    }
    return [NSColor colorWithCalibratedWhite:0.0 alpha:0.10];
}

+ (NSColor *)iconTintColorForDark:(BOOL)dark
{
    if (dark) {
        return [NSColor colorWithCalibratedWhite:0.92 alpha:0.90];
    }
    return [NSColor colorWithCalibratedWhite:0.16 alpha:0.86];
}

+ (NSColor *)iconPressedTintColorForDark:(BOOL)dark
{
    if (dark) {
        return [NSColor colorWithCalibratedWhite:1.0 alpha:1.0];
    }
    return [NSColor colorWithCalibratedWhite:0.05 alpha:1.0];
}

+ (NSColor *)hoverPillColorForDark:(BOOL)dark
{
    if (dark) {
        return [NSColor colorWithCalibratedWhite:1.0 alpha:0.10];
    }
    return [NSColor colorWithCalibratedWhite:0.0 alpha:0.07];
}

+ (NSColor *)pressedPillColorForDark:(BOOL)dark
{
    if (dark) {
        return [NSColor colorWithCalibratedWhite:1.0 alpha:0.16];
    }
    return [NSColor colorWithCalibratedWhite:0.0 alpha:0.12];
}

+ (NSImage *)symbolImageNamed:(NSString *)symbolName
                    pointSize:(CGFloat)pointSize
                       weight:(VLCModernIconWeight)weight
                   canvasSize:(NSSize)canvasSize
                    tintColor:(NSColor *)tintColor
               backgroundFill:(NSColor *)bgFill
                 cornerRadius:(CGFloat)cornerRadius
{
    if (@available(macOS 10.8, *)) {
        NSImage *result = [NSImage imageWithSize:canvasSize flipped:NO drawingHandler:^BOOL(NSRect dstRect) {
            if (bgFill) {
                NSRect bgRect = NSInsetRect(dstRect, 1.0, 1.0);
                NSBezierPath *bgPath = [NSBezierPath bezierPathWithRoundedRect:bgRect
                                                                       xRadius:cornerRadius
                                                                       yRadius:cornerRadius];
                [bgFill setFill];
                [bgPath fill];
            }

            if (@available(macOS 11.0, *)) {
                NSImage *rawSymbol = [NSImage imageWithSystemSymbolName:symbolName
                                               accessibilityDescription:nil];
                if (rawSymbol) {
                    NSFontWeight fw = NSFontWeightRegular;
                    if (weight == VLCModernIconWeightMedium)
                        fw = NSFontWeightMedium;
                    else if (weight == VLCModernIconWeightSemibold)
                        fw = NSFontWeightSemibold;
                    NSImageSymbolConfiguration *config = [NSImageSymbolConfiguration configurationWithPointSize:pointSize
                                                                                                       weight:fw];
                    NSImage *configured = [rawSymbol imageWithSymbolConfiguration:config];
                    if (!configured)
                        configured = rawSymbol;

                    NSSize symSize = configured.size;
                    if (symSize.width > 0 && symSize.height > 0) {
                        NSImage *tinted = [NSImage imageWithSize:symSize flipped:NO drawingHandler:^BOOL(NSRect sRect) {
                            [configured drawInRect:sRect
                                          fromRect:NSZeroRect
                                         operation:NSCompositeSourceOver
                                          fraction:1.0];
                            if (tintColor) {
                                [tintColor setFill];
                                NSRectFillUsingOperation(sRect, NSCompositeSourceAtop);
                            }
                            return YES;
                        }];

                        CGFloat drawX = (dstRect.size.width - symSize.width) / 2.0;
                        CGFloat drawY = (dstRect.size.height - symSize.height) / 2.0;
                        [tinted drawInRect:NSMakeRect(drawX, drawY, symSize.width, symSize.height)
                                  fromRect:NSZeroRect
                                 operation:NSCompositeSourceOver
                                  fraction:1.0];
                        return YES;
                    }
                }
            }

            // Minimal fallback for pre-Big Sur systems
            if (tintColor) {
                [tintColor setFill];
                NSBezierPath *dot = [NSBezierPath bezierPathWithOvalInRect:NSInsetRect(dstRect, dstRect.size.width * 0.34, dstRect.size.height * 0.34)];
                [dot fill];
            }
            return YES;
        }];

        [result setTemplate:NO];
        return result;
    }

    return [[NSImage alloc] initWithSize:canvasSize];
}

+ (NSImage *)playHeroImagePaused:(BOOL)isPaused
                         pressed:(BOOL)pressed
                            dark:(BOOL)dark
                            size:(NSSize)size
{
    if (@available(macOS 10.8, *)) {
        NSImage *result = [NSImage imageWithSize:size flipped:NO drawingHandler:^BOOL(NSRect dstRect) {
            CGFloat diameter = MIN(dstRect.size.width, dstRect.size.height) - 2.0;
            NSRect circleRect = NSMakeRect((dstRect.size.width - diameter) / 2.0,
                                           (dstRect.size.height - diameter) / 2.0,
                                           diameter,
                                           diameter);
            NSBezierPath *circle = [NSBezierPath bezierPathWithOvalInRect:circleRect];

            NSColor *startColor = pressed
                ? [NSColor colorWithSRGBRed:0.90 green:0.369 blue:0.00 alpha:1.0]  // #E65E00
                : [NSColor colorWithSRGBRed:1.00 green:0.627 blue:0.220 alpha:1.0]; // #FFA038
            NSColor *endColor = pressed
                ? [NSColor colorWithSRGBRed:0.80 green:0.310 blue:0.00 alpha:1.0]  // #CC4F00
                : [NSColor colorWithSRGBRed:1.00 green:0.416 blue:0.00 alpha:1.0];  // #FF6A00

            NSGradient *gradient = [[NSGradient alloc] initWithStartingColor:startColor endingColor:endColor];
            [gradient drawInBezierPath:circle angle:-90.0];

            // Subtle crisp white inner rim
            NSBezierPath *rim = [NSBezierPath bezierPathWithOvalInRect:NSInsetRect(circleRect, 0.25, 0.25)];
            [[NSColor colorWithCalibratedWhite:1.0 alpha:pressed ? 0.14 : 0.22] setStroke];
            [rim setLineWidth:0.5];
            [rim stroke];

            NSString *symbolName = isPaused ? @"pause.fill" : @"play.fill";
            CGFloat pointSize = round(diameter * 0.43);
            BOOL drewSymbol = NO;

            if (@available(macOS 11.0, *)) {
                NSImage *rawSymbol = [NSImage imageWithSystemSymbolName:symbolName
                                               accessibilityDescription:nil];
                if (rawSymbol) {
                    NSImageSymbolConfiguration *config = [NSImageSymbolConfiguration configurationWithPointSize:pointSize
                                                                                                       weight:NSFontWeightSemibold];
                    NSImage *configured = [rawSymbol imageWithSymbolConfiguration:config];
                    if (!configured)
                        configured = rawSymbol;

                    NSSize symSize = configured.size;
                    if (symSize.width > 0 && symSize.height > 0) {
                        NSImage *tinted = [NSImage imageWithSize:symSize flipped:NO drawingHandler:^BOOL(NSRect sRect) {
                            [configured drawInRect:sRect
                                          fromRect:NSZeroRect
                                         operation:NSCompositeSourceOver
                                          fraction:1.0];
                            [[NSColor whiteColor] setFill];
                            NSRectFillUsingOperation(sRect, NSCompositeSourceAtop);
                            return YES;
                        }];

                        CGFloat xOffset = isPaused ? 0.0 : 1.0; // optical center for play triangle
                        CGFloat drawX = (dstRect.size.width - symSize.width) / 2.0 + xOffset;
                        CGFloat drawY = (dstRect.size.height - symSize.height) / 2.0;
                        [tinted drawInRect:NSMakeRect(drawX, drawY, symSize.width, symSize.height)
                                  fromRect:NSZeroRect
                                 operation:NSCompositeSourceOver
                                  fraction:1.0];
                        drewSymbol = YES;
                    }
                }
            }

            if (!drewSymbol) {
                [[NSColor whiteColor] setFill];
                CGFloat cx = NSMidX(circleRect);
                CGFloat cy = NSMidY(circleRect);
                CGFloat r = diameter * 0.22;
                if (isPaused) {
                    CGFloat barW = r * 0.55;
                    CGFloat barH = r * 2.0;
                    NSRectFill(NSMakeRect(cx - barW - 1.5, cy - barH / 2.0, barW, barH));
                    NSRectFill(NSMakeRect(cx + 1.5, cy - barH / 2.0, barW, barH));
                } else {
                    NSBezierPath *tri = [NSBezierPath bezierPath];
                    [tri moveToPoint:NSMakePoint(cx - r * 0.65 + 1.0, cy - r)];
                    [tri lineToPoint:NSMakePoint(cx - r * 0.65 + 1.0, cy + r)];
                    [tri lineToPoint:NSMakePoint(cx + r * 1.15 + 1.0, cy)];
                    [tri closePath];
                    [tri fill];
                }
            }

            (void)dark;
            return YES;
        }];

        [result setTemplate:NO];
        return result;
    }

    return [[NSImage alloc] initWithSize:size];
}

+ (NSImage *)sidebarSymbolNamed:(NSString *)symbolName
{
    if (@available(macOS 11.0, *)) {
        NSImage *rawSymbol = [NSImage imageWithSystemSymbolName:symbolName
                                       accessibilityDescription:nil];
        if (rawSymbol) {
            NSImageSymbolConfiguration *config = [NSImageSymbolConfiguration configurationWithPointSize:15.0
                                                                                               weight:NSFontWeightMedium];
            NSImage *configured = [rawSymbol imageWithSymbolConfiguration:config];
            NSImage *result = configured ?: rawSymbol;
            [result setTemplate:YES];
            return result;
        }
    }
    return nil;
}

+ (NSImage *)dropzoneEmblemImageForDark:(BOOL)dark
{
    NSSize canvas = NSMakeSize(92.0, 92.0);
    if (@available(macOS 10.8, *)) {
        NSImage *result = [NSImage imageWithSize:canvas flipped:NO drawingHandler:^BOOL(NSRect dstRect) {
            NSRect squircleRect = NSInsetRect(dstRect, 2.0, 2.0);
            NSBezierPath *squircle = [NSBezierPath bezierPathWithRoundedRect:squircleRect
                                                                     xRadius:24.0
                                                                     yRadius:24.0];

            NSColor *accent = [self accentColorForDark:dark];
            [[accent colorWithAlphaComponent:dark ? 0.14 : 0.11] setFill];
            [squircle fill];

            [[accent colorWithAlphaComponent:0.28] setStroke];
            [squircle setLineWidth:1.0];
            [squircle stroke];

            if (@available(macOS 11.0, *)) {
                NSImage *rawSymbol = [NSImage imageWithSystemSymbolName:@"play.rectangle.on.rectangle.fill"
                                               accessibilityDescription:nil];
                if (!rawSymbol) {
                    rawSymbol = [NSImage imageWithSystemSymbolName:@"film.stack"
                                          accessibilityDescription:nil];
                }
                if (rawSymbol) {
                    NSImageSymbolConfiguration *config = [NSImageSymbolConfiguration configurationWithPointSize:36.0
                                                                                                       weight:NSFontWeightMedium];
                    NSImage *configured = [rawSymbol imageWithSymbolConfiguration:config] ?: rawSymbol;
                    NSSize symSize = configured.size;
                    if (symSize.width > 0 && symSize.height > 0) {
                        NSImage *tinted = [NSImage imageWithSize:symSize flipped:NO drawingHandler:^BOOL(NSRect sRect) {
                            [configured drawInRect:sRect
                                          fromRect:NSZeroRect
                                         operation:NSCompositeSourceOver
                                          fraction:1.0];
                            [accent setFill];
                            NSRectFillUsingOperation(sRect, NSCompositeSourceAtop);
                            return YES;
                        }];

                        CGFloat drawX = (dstRect.size.width - symSize.width) / 2.0;
                        CGFloat drawY = (dstRect.size.height - symSize.height) / 2.0;
                        [tinted drawInRect:NSMakeRect(drawX, drawY, symSize.width, symSize.height)
                                  fromRect:NSZeroRect
                                 operation:NSCompositeSourceOver
                                  fraction:1.0];
                        return YES;
                    }
                }
            }

            [accent setFill];
            NSBezierPath *tri = [NSBezierPath bezierPath];
            CGFloat cx = NSMidX(squircleRect) + 2.0;
            CGFloat cy = NSMidY(squircleRect);
            [tri moveToPoint:NSMakePoint(cx - 12.0, cy - 16.0)];
            [tri lineToPoint:NSMakePoint(cx - 12.0, cy + 16.0)];
            [tri lineToPoint:NSMakePoint(cx + 16.0, cy)];
            [tri closePath];
            [tri fill];
            return YES;
        }];

        [result setTemplate:NO];
        return result;
    }

    return [[NSImage alloc] initWithSize:canvas];
}

+ (void)applyModernButtonStyling:(NSButton *)button
                            dark:(BOOL)dark
                    cornerRadius:(CGFloat)radius
{
    if (!button)
        return;

    [button setBordered:NO];
    [button setWantsLayer:YES];
    button.layer.cornerRadius = radius;
    button.layer.masksToBounds = YES;

    VLCModernButtonHoverTracker *tracker = objc_getAssociatedObject(button, kVLCModernHoverTrackerKey);
    if (!tracker) {
        tracker = [[VLCModernButtonHoverTracker alloc] init];
        objc_setAssociatedObject(button, kVLCModernHoverTrackerKey, tracker, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [tracker attachToButton:button];
    }
    tracker.dark = dark;
    [tracker updateBackgroundAnimated:NO];
}

+ (void)setModernButton:(NSButton *)button
        activeHighlight:(BOOL)active
                   dark:(BOOL)dark
{
    if (!button)
        return;

    VLCModernButtonHoverTracker *tracker = objc_getAssociatedObject(button, kVLCModernHoverTrackerKey);
    if (!tracker) {
        [self applyModernButtonStyling:button dark:dark cornerRadius:7.0];
        tracker = objc_getAssociatedObject(button, kVLCModernHoverTrackerKey);
    }
    tracker.dark = dark;
    tracker.active = active;
    [tracker updateBackgroundAnimated:NO];
}

+ (void)stylePrimaryPillButton:(NSButton *)button dark:(BOOL)dark
{
    if (!button)
        return;

    if (![button.cell isKindOfClass:[VLCModernPrimaryButtonCell class]]) {
        NSString *capturedTitle = button.title ?: @"";
        id target = button.target;
        SEL action = button.action;
        NSString *toolTip = button.toolTip;
        BOOL enabled = button.isEnabled;

        VLCModernPrimaryButtonCell *cell = [[VLCModernPrimaryButtonCell alloc] initTextCell:@""];
        cell.customTitle = capturedTitle;
        cell.title = @"";
        cell.bordered = NO;
        cell.bezelStyle = NSShadowlessSquareBezelStyle;
        cell.alignment = NSTextAlignmentCenter;
        cell.target = target;
        cell.action = action;
        cell.enabled = enabled;
        [cell accessibilitySetOverrideValue:capturedTitle forAttribute:NSAccessibilityTitleAttribute];
        [button setCell:cell];
        button.title = @"";
        if (toolTip)
            [button setToolTip:toolTip];
    }

    VLCModernPrimaryButtonCell *cell = (VLCModernPrimaryButtonCell *)button.cell;
    if (button.title.length > 0) {
        cell.customTitle = button.title;
        [cell accessibilitySetOverrideValue:button.title forAttribute:NSAccessibilityTitleAttribute];
    }
    cell.title = @"";
    cell.darkStyle = dark;

    // AppKit on newer macOS versions keeps internal NSButtonBezelView /
    // NSButtonTextField subviews created from the nib even after replacing
    // the cell and clearing the title; hide them so only our custom cell draws.
    for (NSView *subview in button.subviews) {
        subview.hidden = YES;
    }

    BOOL hasWidth = NO;
    BOOL hasHeight = NO;
    for (NSLayoutConstraint *constraint in button.constraints) {
        if (constraint.firstItem == button &&
            constraint.secondItem == nil &&
            constraint.relation == NSLayoutRelationEqual) {
            if (constraint.firstAttribute == NSLayoutAttributeWidth) {
                constraint.constant = 148.0;
                hasWidth = YES;
            } else if (constraint.firstAttribute == NSLayoutAttributeHeight) {
                constraint.constant = 32.0;
                hasHeight = YES;
            }
        }
    }
    if (!hasWidth) {
        [button addConstraint:[NSLayoutConstraint constraintWithItem:button
                                                           attribute:NSLayoutAttributeWidth
                                                           relatedBy:NSLayoutRelationEqual
                                                              toItem:nil
                                                           attribute:NSLayoutAttributeNotAnAttribute
                                                          multiplier:1.0
                                                            constant:148.0]];
    }
    if (!hasHeight) {
        [button addConstraint:[NSLayoutConstraint constraintWithItem:button
                                                           attribute:NSLayoutAttributeHeight
                                                           relatedBy:NSLayoutRelationEqual
                                                              toItem:nil
                                                           attribute:NSLayoutAttributeNotAnAttribute
                                                          multiplier:1.0
                                                            constant:32.0]];
    }
    [button invalidateIntrinsicContentSize];

    VLCModernPrimaryHoverTracker *tracker = objc_getAssociatedObject(button, kVLCModernPrimaryHoverTrackerKey);
    if (!tracker) {
        tracker = [[VLCModernPrimaryHoverTracker alloc] init];
        objc_setAssociatedObject(button, kVLCModernPrimaryHoverTrackerKey, tracker, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [tracker attachToButton:button];
    }

    [button setNeedsDisplay:YES];
}

+ (void)updateHeightConstraintOfView:(NSView *)view toConstant:(CGFloat)constant
{
    if (!view)
        return;

    for (NSLayoutConstraint *constraint in view.constraints) {
        if (constraint.firstItem == view &&
            constraint.secondItem == nil &&
            constraint.firstAttribute == NSLayoutAttributeHeight &&
            constraint.relation == NSLayoutRelationEqual) {
            constraint.constant = constant;
            return;
        }
    }
    if (view.superview) {
        for (NSLayoutConstraint *constraint in view.superview.constraints) {
            if (constraint.firstItem == view &&
                constraint.secondItem == nil &&
                constraint.firstAttribute == NSLayoutAttributeHeight &&
                constraint.relation == NSLayoutRelationEqual) {
                constraint.constant = constant;
                return;
            }
        }
    }
}

+ (void)updateWidthConstraintOfView:(NSView *)view toConstant:(CGFloat)constant
{
    if (!view)
        return;

    for (NSLayoutConstraint *constraint in view.constraints) {
        if (constraint.firstItem == view &&
            constraint.secondItem == nil &&
            constraint.firstAttribute == NSLayoutAttributeWidth &&
            constraint.relation == NSLayoutRelationEqual) {
            constraint.constant = constant;
            return;
        }
    }
    if (view.superview) {
        for (NSLayoutConstraint *constraint in view.superview.constraints) {
            if (constraint.firstItem == view &&
                constraint.secondItem == nil &&
                constraint.firstAttribute == NSLayoutAttributeWidth &&
                constraint.relation == NSLayoutRelationEqual) {
                constraint.constant = constant;
                return;
            }
        }
    }
}

@end

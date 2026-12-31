/*****************************************************************************
 * VLCBottomBarView.m
 *****************************************************************************
 * Copyright (C) 2017-2018 VLC authors and VideoLAN
 * $Id$
 *
 * Authors: Marvin Scholz <epirat07 at gmail dot com>
 *          Felix Paul Kühne <fkuehne at videolan dot org>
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

#import "VLCBottomBarView.h"
#import "CompatibilityFixes.h"
#import "NSGradient+VLCAdditions.h"
#import "VLCModernTheme.h"

@interface VLCBottomBarView () {
    NSView *_effectView;
}

@end

@implementation VLCBottomBarView

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super initWithCoder:coder];

    if (self) {
        [self commonInit];
    }

    return self;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
    self = [super initWithFrame:frameRect];

    if (self) {
        [self commonInit];
    }

    return self;
}

- (instancetype)init
{
    self = [super init];

    if (self) {
        [self commonInit];
    }

    return self;
}

- (void)commonInit
{
    _isDark = [VLCModernTheme isDarkAppearanceForView:self];

    _lightGradient = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:0.96 green:0.96 blue:0.97 alpha:1.0]
                                                   endingColor:[NSColor colorWithSRGBRed:0.94 green:0.94 blue:0.95 alpha:1.0]];
    _lightStroke = [VLCModernTheme hairlineColorForDark:NO];

    _darkGradient = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:0.11 green:0.11 blue:0.125 alpha:1.0]
                                                  endingColor:[NSColor colorWithSRGBRed:0.09 green:0.09 blue:0.105 alpha:1.0]];
    _darkStroke = [VLCModernTheme hairlineColorForDark:YES];

    [self installVisualEffectViewIfNeeded];

    if (@available(macOS 10.14, *)) {
        [self viewDidChangeEffectiveAppearance];
    }
}

- (void)awakeFromNib
{
    [super awakeFromNib];
    [self installVisualEffectViewIfNeeded];
    [VLCModernTheme updateHeightConstraintOfView:self toConstant:50.0];
}

- (void)installVisualEffectViewIfNeeded
{
    if (_effectView)
        return;

    if (@available(macOS 10.10, *)) {
        NSVisualEffectView *effectView = [[NSVisualEffectView alloc] initWithFrame:self.bounds];
        effectView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        effectView.blendingMode = NSVisualEffectBlendingModeWithinWindow;
        effectView.state = NSVisualEffectStateFollowsWindowActiveState;
        if (@available(macOS 10.14, *)) {
            effectView.material = NSVisualEffectMaterialHeaderView;
        } else {
            effectView.material = _isDark ? NSVisualEffectMaterialDark : NSVisualEffectMaterialLight;
        }
        _effectView = effectView;
        [self addSubview:_effectView positioned:NSWindowBelow relativeTo:nil];
    }
}

- (void)drawRect:(NSRect)dirtyRect
{
    NSRect barRect = self.bounds;
    if (NSIsEmptyRect(barRect))
        return;

    NSColor *tintColor = _isDark
        ? [NSColor colorWithSRGBRed:0.086 green:0.086 blue:0.102 alpha:0.72]
        : [NSColor colorWithSRGBRed:0.965 green:0.965 blue:0.976 alpha:0.78];
    [tintColor setFill];
    NSRectFillUsingOperation(barRect, NSCompositeSourceOver);

    // Crisp 1pt top hairline separator
    NSRect separatorRect = NSMakeRect(NSMinX(barRect), NSMaxY(barRect) - 1.0, NSWidth(barRect), 1.0);
    [[VLCModernTheme hairlineColorForDark:_isDark] setFill];
    NSRectFillUsingOperation(separatorRect, NSCompositeSourceOver);
}

- (BOOL)isFlipped
{
    return NO;
}

- (void)viewDidChangeEffectiveAppearance
{
    if (@available(macOS 10_14, *)) {
        _isDark = [VLCModernTheme isDarkAppearanceForView:self];
        if (_effectView) {
            ((NSVisualEffectView *)_effectView).material = NSVisualEffectMaterialHeaderView;
        }
        [self setNeedsDisplay:YES];
    }
}

@end

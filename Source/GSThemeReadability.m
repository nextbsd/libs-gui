/** <title>GSThemeReadability</title>

   <abstract>Readable text where an application chose one colour of a
   pair and the theme the other</abstract>

   Copyright (C) 2026 Free Software Foundation, Inc.

   This file is part of the GNU Objective C User interface library.

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.

   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.	 See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public
   License along with this library; see the file COPYING.LIB.
   If not, see <http://www.gnu.org/licenses/> or write to the
   Free Software Foundation, 51 Franklin Street, Fifth Floor,
   Boston, MA 02110-1301, USA.
*/

#import <Foundation/NSBundle.h>
#import <Foundation/NSMapTable.h>
#import "AppKit/NSBox.h"
#import "AppKit/NSBrowser.h"
#import "AppKit/NSClipView.h"
#import "AppKit/NSColor.h"
#import "AppKit/NSColorList.h"
#import "AppKit/NSGraphics.h"
#import "AppKit/NSImage.h"
#import "AppKit/NSMatrix.h"
#import "AppKit/NSTableHeaderView.h"
#import "AppKit/NSTableView.h"
#import "AppKit/NSText.h"
#import "AppKit/NSTextField.h"
#import "AppKit/NSView.h"
#import "AppKit/NSWindow.h"
#import "GSThemePrivate.h"

/* The background the current cell's text is drawn on (see
   GSSetTextDrawingBackground()).  Drawing happens on one thread. */
static NSColor *textDrawingBackground = nil;

NSColor *
GSSetTextDrawingBackground(NSColor *color)
{
  NSColor *previous = textDrawingBackground;

  textDrawingBackground = color;
  return previous;
}

NSColor *
GSTextDrawingBackground(void)
{
  return textDrawingBackground;
}

NSColor *
GSReadableTextColor(NSColor *text, NSColor *background)
{
  GSTheme *theme;

  if (text == nil || background == nil)
    {
      return text;
    }
  theme = [GSTheme theme];
  return [theme readableTextColor: text
		    forBackground: background
		    textFromTheme: [theme isThemeColor: text]
	      backgroundFromTheme: [theme isThemeColor: background]];
}

/* YES when an instance of cls draws itself in code outside the GUI
   library: some class between it and the nearest GUI library class
   overrides -drawRect:. */
static BOOL
drawsItselfOutsideGUI(Class cls)
{
  static NSMapTable *known = nil;
  static NSBundle *gui = nil;
  void *found;
  Class kit;
  BOOL draws;

  if (known == nil)
    {
      known = NSCreateMapTable(NSNonOwnedPointerMapKeyCallBacks,
			       NSIntegerMapValueCallBacks, 64);
      gui = RETAIN([NSBundle bundleForClass: [NSView class]]);
    }
  found = NSMapGet(known, (void *)cls);
  if (found != NULL)
    {
      return (found == (void *)(uintptr_t)2);
    }
  for (kit = cls; kit != Nil; kit = [kit superclass])
    {
      if ([NSBundle bundleForClass: kit] == gui)
	{
	  break;
	}
    }
  draws = (kit != cls
    && [cls instanceMethodForSelector: @selector(drawRect:)]
       != [kit instanceMethodForSelector: @selector(drawRect:)]);
  NSMapInsert(known, (void *)cls, (void *)(uintptr_t)(draws ? 2 : 1));
  return draws;
}

@implementation GSTheme (TextReadability)

- (NSColor *) readableTextColor: (NSColor *)textColor
		  forBackground: (NSColor *)backgroundColor
		  textFromTheme: (BOOL)textFromTheme
	    backgroundFromTheme: (BOOL)backgroundFromTheme
{
  return textColor;
}

- (NSImage *) readableImage: (NSImage *)image
	      forBackground: (NSColor *)backgroundColor
	backgroundFromTheme: (BOOL)backgroundFromTheme
{
  return image;
}

- (BOOL) isThemeColor: (NSColor *)color
{
  return color != nil
    && [[color colorSpaceName] isEqualToString: NSNamedColorSpace]
    && [[color catalogNameComponent] isEqualToString: @"System"];
}

- (NSColor *) backgroundColorBehindView: (NSView *)view
{
  NSView *v;

  for (v = view; v != nil; v = [v superview])
    {
      if ([v isKindOfClass: [NSTableView class]]
	|| [v isKindOfClass: [NSTableHeaderView class]]
	|| [v isKindOfClass: [NSBrowser class]])
	{
	  /* Rows, columns and their cells are coloured on their own. */
	  return nil;
	}
      if ([v isKindOfClass: [NSText class]])
	{
	  if ([(NSText *)v drawsBackground])
	    return [(NSText *)v backgroundColor];
	}
      else if ([v isKindOfClass: [NSClipView class]])
	{
	  if ([(NSClipView *)v drawsBackground])
	    return [(NSClipView *)v backgroundColor];
	}
      else if ([v isKindOfClass: [NSTextField class]])
	{
	  if ([(NSTextField *)v drawsBackground])
	    return [(NSTextField *)v backgroundColor];
	}
      else if ([v isKindOfClass: [NSMatrix class]])
	{
	  if ([(NSMatrix *)v drawsBackground])
	    return [(NSMatrix *)v backgroundColor];
	}
      else if ([v isKindOfClass: [NSBox class]])
	{
	  if ([(NSBox *)v boxType] == NSBoxCustom
	    && ![(NSBox *)v isTransparent])
	    return [(NSBox *)v fillColor];
	}
      if (drawsItselfOutsideGUI([v class]))
	{
	  /* An application's own drawing: what it paints isn't known. */
	  return nil;
	}
    }
  return [[view window] backgroundColor];
}

@end

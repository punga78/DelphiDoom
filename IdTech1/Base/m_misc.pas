//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Main loop menu stuff.
//  Default Config File.
//  Screenshots.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit m_misc;

// What is left of the unit: the options of the screenshots and the texts of the booleans
// (issue #145). The defaults of the configuration file are TEngineDefaults
// (DelphiDoom.Engine.Configuration.Defaults), the screenshots TEngineScreenshotService
// (DelphiDoom.Engine.Screenshot.Service) and the whole files TEngineFiles
// (DelphiDoom.Engine.Platform.Files): the composition root gives them to their users.

interface

//
// MISC
//

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TMiscState = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // write a JPEG file next to the TGA or PNG one
      mirrorjpgsshot: Boolean = True;
      // issue #277: the former unit variables, in their order
      screenshotformat: string = 'PNG';
      yesnoStrings: array[boolean] of string = ('NO', 'YES');
      truefalseStrings: array[boolean] of string = ('FALSE', 'TRUE');
  end;

implementation

end.

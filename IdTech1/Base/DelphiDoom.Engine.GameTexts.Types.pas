{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the class of the DeHackEd texts of the game            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GameTexts.Types;

{$I Doom32.inc}

interface

uses
{$IF DEFINED(HERETIC)}
  h_strings;
{$ELSEIF DEFINED(HEXEN)}
  xn_strings;
{$ELSE}
  d_englsh;
{$IFEND}

type
  /// <summary>
  /// The class of the texts of the game being compiled (issue #278): the game is a compile-time define of the
  /// project, so the shared units of Base read <c>TGameTexts.NAME</c> without a branch per game. It is an alias
  /// of a type: it generates no code.
  /// </summary>
{$IF DEFINED(HERETIC)}
  TGameTexts = THereticTexts;
{$ELSEIF DEFINED(HEXEN)}
  TGameTexts = THexenTexts;
{$ELSEIF DEFINED(STRIFE)}
  TGameTexts = TStrifeTexts;
{$ELSE}
  TGameTexts = TDoomTexts;
{$IFEND}

implementation

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - the contracts of the preprocessor              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Scanner.Preprocessor.Intf;

{$I DelphiDoom.Scanner.inc}

interface

type
  /// <summary>
  ///   Prepares the text of a script: includes, directives and defines. Two calls do not share
  ///   anything (the defines of a script do not stay for the next one)
  /// </summary>
  IScriptTextPreprocessor = interface
    ['{C3A85E17-4D92-4B6F-A0E8-2F71D95B6C04}']
    /// <summary>AAddComment puts a // comment before and after the text of each include</summary>
    function Preprocess(const AText: string; AAddComment: Boolean): string;
  end;

implementation

end.

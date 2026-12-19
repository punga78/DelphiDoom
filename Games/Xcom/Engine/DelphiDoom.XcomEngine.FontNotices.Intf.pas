{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the fonts chosen in the options take       }
{  effect while the game runs (issue 184)                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.FontNotices.Intf;

{$I DelphiDoom.XcomEngine.inc}

interface

uses
  DelphiDoom.XcomEngine.Resources.Intf;

type
  /// <summary>
  ///   What a font overlay can tell the user once it was applied: the fonts of the system that could not be used
  ///   as chosen, in words that mean something to a player (the log has the technical ones)
  /// </summary>
  IXcomFontNotices = interface
    /// <summary>Returns the notices produced by the last font reload.</summary>
    ['{7F3B1C90-5A2E-4D67-8B14-183000000025}']
    function Notices: TArray<string>;
  end;

implementation

end.

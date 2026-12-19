{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - what the states ask of the rules and the  }
{  surface sets of the loaded mod (the part of Mod that the strategy screens   }
{  use) Derived from OpenXcom (the OpenXcom Developers), available under the   }
{  GNU General Public License, version 3 or (at your option) any later         }
{  version; see Games\Xcom\Formats\README.md for the license of this unit      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.ExtraSurfaces.Intf;

{$I DelphiDoom.XcomEngine.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.SurfaceSet, DelphiDoom.XcomMod.Ruleset,
  DelphiDoom.XcomMod.ModFiles.Intf;

type
  /// <summary>
  ///   The extra sprites of the rules that are one picture (singleImage: InvCopy, InvPaste...), which
  ///   Mod::getSurface gives. An optional interface of the object that implements IXcomGameRules (ask with
  ///   Supports). The implementation owns what it returns
  /// </summary>
  IXcomExtraSurfaces = interface
    ['{7D1C5E38-4B92-4A06-8F3D-2E90B1A7C655}']
    /// <summary>The picture of the name (as the rules write it), nil when the rules have no single image of that name</summary>
    function GetExtraSurface(const AName: string): TXcomSurface;
  end;

implementation

end.

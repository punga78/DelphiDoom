{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of d_delphi for the 3D models of Speed                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Common\d_delphi.pas in DelphiDoom.Tests.Speed only: mdl_base (the base class of
// the models of OpenGL) and the models of Speed take from it just float and the name TDStringList.
unit d_delphi;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes;

type
  float = Single;
  Pfloat = ^float;
  /// <summary>Only the name: the models of Speed receive nil for the frames to merge</summary>
  TDStringList = class(TStringList);

implementation

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - the default values of the options     }
{  that the saved game reads (Options::soldierDiaries and the psi ones)        }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.DefaultSettings;

{$I DelphiDoom.XcomSave.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSave.Settings.Intf;

type
  /// <summary>The defaults of Options.cpp: diaries on, no psi strength improvement and no evaluation</summary>
  TXcomDefaultSaveSettings = class(TInterfacedObject, IXcomSaveSettings)
  public
    /// <summary>Returns whether the soldier diaries are enabled.</summary>
    function SoldierDiaries: Boolean;
    /// <summary>Returns whether psi strength can improve.</summary>
    function AllowPsiStrengthImprovement: Boolean;
    /// <summary>Returns whether psi strength is evaluated.</summary>
    function PsiStrengthEval: Boolean;
  end;

implementation

function TXcomDefaultSaveSettings.SoldierDiaries: Boolean;
begin
  Result := True;
end;

function TXcomDefaultSaveSettings.AllowPsiStrengthImprovement: Boolean;
begin
  Result := False;
end;

function TXcomDefaultSaveSettings.PsiStrengthEval: Boolean;
begin
  Result := False;
end;

end.

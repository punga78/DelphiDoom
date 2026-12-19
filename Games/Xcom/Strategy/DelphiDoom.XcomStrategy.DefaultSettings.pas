{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom strategy library - the default options of OpenXcom         }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomStrategy.DefaultSettings;

{$I DelphiDoom.XcomStrategy.inc}

interface

uses
  DelphiDoom.XcomStrategy.Settings.Intf;

type
  /// <summary>The values of Options.cpp: no aggressive retaliation, no storage limits, monthly psi training, autosave on</summary>
  TXcomDefaultStrategySettings = class(TInterfacedObject, IXcomStrategySettings)
  public
    /// <summary>Returns False: retaliation is not aggressive.</summary>
    function AggressiveRetaliation: Boolean;
    /// <summary>Returns False: the storage limits are not enforced.</summary>
    function StorageLimitsEnforced: Boolean;
    /// <summary>Returns False: psionic training is not allowed at any time.</summary>
    function AnytimePsiTraining: Boolean;
    /// <summary>Returns True: the game is saved automatically.</summary>
    function Autosave: Boolean;
  end;

implementation

{ TXcomDefaultStrategySettings }

function TXcomDefaultStrategySettings.AggressiveRetaliation: Boolean;
begin
  Result := False;
end;

function TXcomDefaultStrategySettings.StorageLimitsEnforced: Boolean;
begin
  Result := False;
end;

function TXcomDefaultStrategySettings.AnytimePsiTraining: Boolean;
begin
  Result := False;
end;

function TXcomDefaultStrategySettings.Autosave: Boolean;
begin
  Result := True;
end;

end.

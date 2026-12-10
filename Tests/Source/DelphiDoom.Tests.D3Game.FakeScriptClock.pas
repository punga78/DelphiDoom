{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a fake of the clock of the   }
{  script machine                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeScriptClock;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ScriptClock.Intf, DelphiDoom.Tests.DoomScript.Fakes;

type
  /// <summary>Gives the time of the game to the fake host of the script machine</summary>
  TD3FakeScriptClock = class(TInterfacedObject, ID3ScriptClock)
  strict private
    FHost: TDoomScriptFakeHost;
  public
    /// <summary>Over the host of the rig (not owned)</summary>
    constructor Create(const AHost: TDoomScriptFakeHost);
    /// <summary>Sets the time and the real client time of the host</summary>
    procedure SetTime(const ATime: Integer);
  end;

implementation

constructor TD3FakeScriptClock.Create(const AHost: TDoomScriptFakeHost);
begin
  inherited Create;
  FHost := AHost;
end;

procedure TD3FakeScriptClock.SetTime(const ATime: Integer);
begin
  FHost.Time := ATime;
  FHost.RealClientTime := ATime;
end;

end.

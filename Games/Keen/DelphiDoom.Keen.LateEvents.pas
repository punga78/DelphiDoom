{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the events of the game, bound after the parts     }
{  that raise them are made                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.LateEvents;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, DelphiDoom.Keen.Types, DelphiDoom.Keen.Intf, DelphiDoom.Keen.GameEvents.Intf;

type
  /// <summary>
  ///   The actors tell the game what happens (a sound, the death of Keen, the keys at the end of a frame) and the
  ///   game is made of the actors: this stands for the game until it exists. A call before Bind is an
  ///   EKeenException. The link is weak: the game is owned by who composed it
  /// </summary>
  TKeenLateEvents = class(TInterfacedObject, IKeenGameEvents)
  strict private
    [weak] FTarget: IKeenGameEvents;
    function Target: IKeenGameEvents;
  public
    /// <summary>Binds the target event sink that the calls are forwarded to.</summary>
    procedure Bind(const ATarget: IKeenGameEvents);
    /// <summary>Forwards the kill Keen event to the bound target.</summary>
    procedure KillKeen;
    /// <summary>Forwards the play sound event to the bound target.</summary>
    procedure PlaySound(ASound: Integer);
    /// <summary>Forwards the check keys event to the bound target.</summary>
    procedure CheckKeys;
    /// <summary>Asks the bound target whether a game was loaded.</summary>
    function IsGameLoaded: Boolean;
    /// <summary>Forwards the begin play event to the bound target.</summary>
    procedure BeginPlay;
    /// <summary>Forwards the clear god mode event to the bound target.</summary>
    procedure ClearGodMode;
    /// <summary>Asks the bound target whether god mode is on.</summary>
    function IsGodMode: Boolean;
    /// <summary>Asks the bound target whether the jump cheat is on.</summary>
    function IsJumpCheat: Boolean;
    /// <summary>Forwards the need bombs message to the bound target.</summary>
    procedure ShowNeedBombs;
  end;

implementation

const
  SLateNotBound = 'Keen: an event of the game was raised before the game was bound';

{ TKeenLateEvents }

procedure TKeenLateEvents.Bind(const ATarget: IKeenGameEvents);
begin
  FTarget := ATarget;
end;

function TKeenLateEvents.Target: IKeenGameEvents;
begin
  Result := FTarget;
  if not Assigned(Result) then
    raise EKeenException.Create(SLateNotBound);
end;

procedure TKeenLateEvents.KillKeen;
begin
  Target.KillKeen;
end;

procedure TKeenLateEvents.PlaySound(ASound: Integer);
begin
  Target.PlaySound(ASound);
end;

procedure TKeenLateEvents.CheckKeys;
begin
  Target.CheckKeys;
end;

function TKeenLateEvents.IsGameLoaded: Boolean;
begin
  Result := Target.IsGameLoaded;
end;

procedure TKeenLateEvents.BeginPlay;
begin
  Target.BeginPlay;
end;

procedure TKeenLateEvents.ClearGodMode;
begin
  Target.ClearGodMode;
end;

function TKeenLateEvents.IsGodMode: Boolean;
begin
  Result := Target.IsGodMode;
end;

function TKeenLateEvents.IsJumpCheat: Boolean;
begin
  Result := Target.IsJumpCheat;
end;

procedure TKeenLateEvents.ShowNeedBombs;
begin
  Target.ShowNeedBombs;
end;

end.

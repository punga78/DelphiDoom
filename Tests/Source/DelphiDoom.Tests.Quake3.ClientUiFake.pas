{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - a ui that writes down what it  }
{  is asked                                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ClientUiFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes, DelphiDoom.Q3Host.ClientUi.Intf;

type
  /// <summary>
  ///   A ui with a state the test sets: a menu that opens takes the keys (Active). The calls that reach the module
  ///   are written in the lines, which are not owned
  /// </summary>
  TQ3FakeClientUi = class(TInterfacedObject, IQ3ClientUi)
  strict private
    FCalls: TStrings;
  public
    /// <summary>True after Start, until Stop</summary>
    Running: Boolean;
    /// <summary>A menu is up</summary>
    Active: Boolean;
    /// <summary>The answer of IsFullscreen</summary>
    Fullscreen: Boolean;
    /// <summary>The key that closes the menu when it is pressed, 0 for none</summary>
    ClosingKey: Integer;
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    procedure Start(AInGameLoad: Boolean);
    /// <inheritdoc/>
    procedure Stop;
    /// <inheritdoc/>
    function IsRunning: Boolean;
    /// <inheritdoc/>
    function IsActive: Boolean;
    /// <inheritdoc/>
    function IsFullscreen: Boolean;
    /// <inheritdoc/>
    procedure Refresh;
    /// <inheritdoc/>
    procedure OpenMenu(AMenu: Integer);
    /// <inheritdoc/>
    procedure DrawConnectScreen(AOverlay: Boolean);
    /// <inheritdoc/>
    procedure KeyEvent(AKey: Integer; ADown: Boolean);
    /// <inheritdoc/>
    procedure MouseEvent(ADeltaX, ADeltaY: Integer);
    /// <inheritdoc/>
    function ConsoleCommand: Boolean;
  end;

implementation

uses
  System.SysUtils;

{ TQ3FakeClientUi }

constructor TQ3FakeClientUi.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

procedure TQ3FakeClientUi.Start(AInGameLoad: Boolean);
begin
  FCalls.Add('ui start ' + IntToStr(Ord(AInGameLoad)));
  Running := True;
end;

procedure TQ3FakeClientUi.Stop;
begin
  FCalls.Add('ui stop');
  Running := False;
  Active := False;
end;

function TQ3FakeClientUi.IsRunning: Boolean;
begin
  Result := Running;
end;

function TQ3FakeClientUi.IsActive: Boolean;
begin
  Result := Active;
end;

function TQ3FakeClientUi.IsFullscreen: Boolean;
begin
  Result := Fullscreen;
end;

procedure TQ3FakeClientUi.Refresh;
begin
  FCalls.Add('refresh');
end;

procedure TQ3FakeClientUi.OpenMenu(AMenu: Integer);
begin
  FCalls.Add('menu ' + IntToStr(AMenu));
  Active := AMenu <> Q3_UIMENU_NONE;
end;

procedure TQ3FakeClientUi.DrawConnectScreen(AOverlay: Boolean);
begin
  FCalls.Add('connect ' + IntToStr(Ord(AOverlay)));
end;

procedure TQ3FakeClientUi.KeyEvent(AKey: Integer; ADown: Boolean);
begin
  FCalls.Add(Format('key %d %d', [AKey, Ord(ADown)]));
  if ADown and (AKey = ClosingKey) then
    Active := False;
end;

procedure TQ3FakeClientUi.MouseEvent(ADeltaX, ADeltaY: Integer);
begin
  FCalls.Add(Format('mouse %d %d', [ADeltaX, ADeltaY]));
end;

function TQ3FakeClientUi.ConsoleCommand: Boolean;
begin
  FCalls.Add('command');
  Result := False;
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - a gui of the gui library for the      }
{  session                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SessionGui;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Gui.UserInterface, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.SessionMenu.Intf,
  DelphiDoom.Doom3.GuiWindowProbe.Intf;

type
  /// <summary>
  ///   <c>ID3SessionGui</c> over a <c>TGuiUserInterface</c> of <c>IdTech4\Gui</c> (not owned: the manager of the guis
  ///   owns it and outlives the adapter). The events of the host become events of the gui with the same numbers
  /// </summary>
  TD3SessionGui = class(TInterfacedObject, ID3SessionGui, ID3GuiWindowProbe)
  strict private
    FGui: TGuiUserInterface;
  public
    /// <summary>EArgumentNilException when the gui is nil</summary>
    constructor Create(const AGui: TGuiUserInterface);
    { ID3SessionGui }
    /// <summary>The source file of the gui</summary>
    function GetName: AnsiString;
    /// <summary>TGuiUserInterface.HandleEvent</summary>
    function HandleEvent(const AEvent: TD3SysEvent; const ATime: Integer): AnsiString;
    /// <summary>TGuiUserInterface.Activate</summary>
    function Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
    /// <summary>TGuiUserInterface.HandleNamedEvent</summary>
    procedure HandleNamedEvent(const AName: AnsiString);
    /// <summary>TGuiUserInterface.StateChanged</summary>
    procedure StateChanged(const ATime: Integer; const ARedraw: Boolean);
    /// <summary>A key of the state</summary>
    procedure SetStateString(const AName, AValue: AnsiString);
    /// <summary>A key of the state as an integer</summary>
    procedure SetStateInt(const AName: AnsiString; const AValue: Integer);
    /// <summary>A key of the state as a float</summary>
    procedure SetStateFloat(const AName: AnsiString; const AValue: Single);
    /// <summary>A key of the state</summary>
    function GetStateString(const AName: AnsiString): AnsiString;
    /// <summary>A key of the state as an integer</summary>
    function GetStateInt(const AName: AnsiString): Integer;
    /// <summary>A key of the state as a float</summary>
    function GetStateFloat(const AName: AnsiString): Single;
    /// <summary>A key of the state as a boolean</summary>
    function GetStateBool(const AName: AnsiString): Boolean;
    /// <summary>Removes a key of the state</summary>
    procedure DeleteStateVar(const AName: AnsiString);
    /// <summary>TGuiUserInterface.SetKeyBindingNames</summary>
    procedure SetKeyBindingNames;
    /// <summary>TGuiUserInterface.Redraw</summary>
    procedure Redraw(const ATime: Integer);
    { ID3GuiWindowProbe }
    /// <summary>The cursor of the gui</summary>
    procedure GetCursor(out AX, AY: Single);
    /// <summary>The center of the window of that name (draw windows of the desktop and below)</summary>
    function TryWindowCenter(const AName: AnsiString; out AX, AY: Single): Boolean;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Gui.Window, DelphiDoom.Gui.Window.Keys;

constructor TD3SessionGui.Create(const AGui: TGuiUserInterface);
begin
  inherited Create;
  if not Assigned(AGui) then
    raise EArgumentNilException.Create('AGui');
  FGui := AGui;
end;

function TD3SessionGui.GetName: AnsiString;
begin
  Result := FGui.SourceFile;
end;

function TD3SessionGui.HandleEvent(const AEvent: TD3SysEvent; const ATime: Integer): AnsiString;
var
  LUpdateVisuals: Boolean;
begin
  LUpdateVisuals := False;
  Result := FGui.HandleEvent(TGuiSysEvent.Make(AEvent.EvType, AEvent.EvValue, AEvent.EvValue2), ATime,
    LUpdateVisuals);
end;

function TD3SessionGui.Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
begin
  Result := FGui.Activate(AActivate, ATime);
end;

procedure TD3SessionGui.HandleNamedEvent(const AName: AnsiString);
begin
  FGui.HandleNamedEvent(AName);
end;

procedure TD3SessionGui.StateChanged(const ATime: Integer; const ARedraw: Boolean);
begin
  FGui.StateChanged(ATime, ARedraw);
end;

procedure TD3SessionGui.SetStateString(const AName, AValue: AnsiString);
begin
  FGui.SetStateString(AName, AValue);
end;

procedure TD3SessionGui.SetStateInt(const AName: AnsiString; const AValue: Integer);
begin
  FGui.SetStateInt(AName, AValue);
end;

procedure TD3SessionGui.SetStateFloat(const AName: AnsiString; const AValue: Single);
begin
  FGui.SetStateFloat(AName, AValue);
end;

function TD3SessionGui.GetStateString(const AName: AnsiString): AnsiString;
begin
  Result := FGui.GetStateString(AName);
end;

function TD3SessionGui.GetStateInt(const AName: AnsiString): Integer;
begin
  Result := FGui.GetStateInt(AName);
end;

function TD3SessionGui.GetStateFloat(const AName: AnsiString): Single;
begin
  Result := FGui.GetStateFloat(AName);
end;

function TD3SessionGui.GetStateBool(const AName: AnsiString): Boolean;
begin
  Result := FGui.GetStateBool(AName);
end;

procedure TD3SessionGui.DeleteStateVar(const AName: AnsiString);
begin
  FGui.DeleteStateVar(AName);
end;

procedure TD3SessionGui.SetKeyBindingNames;
begin
  FGui.SetKeyBindingNames;
end;

procedure TD3SessionGui.Redraw(const ATime: Integer);
begin
  FGui.Redraw(ATime);
end;

procedure TD3SessionGui.GetCursor(out AX, AY: Single);
begin
  AX := FGui.Context.CursorX;
  AY := FGui.Context.CursorY;
end;

function TD3SessionGui.TryWindowCenter(const AName: AnsiString; out AX, AY: Single): Boolean;
var
  LWindow: TGuiWindow;
  LSimple: Boolean;
begin
  AX := 0.0;
  AY := 0.0;
  LWindow := nil;
  if Assigned(FGui.Desktop) then
    LWindow := FGui.Desktop.FindDrawWindow(AName, LSimple);
  Result := Assigned(LWindow);
  if Result then
  begin
    AX := LWindow.ActualX + LWindow.DrawRect.W / 2;
    AY := LWindow.ActualY + LWindow.DrawRect.H / 2;
  end;
end;

end.

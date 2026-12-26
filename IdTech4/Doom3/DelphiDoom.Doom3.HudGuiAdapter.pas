{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - a gui of the hud for the game         }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.HudGuiAdapter;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Gui.UserInterface, DelphiDoom.D3Render.GuiModel,
  DelphiDoom.D3Render.GuiModelDeviceContext, DelphiDoom.D3Game.HudGui.Intf;

type
  /// <summary>
  ///   A gui of the manager of the hud as the player of the game sees it (ID3HudGui). Every redraw starts from an
  ///   empty gui model (tr.guiModel is cleared at every frame of the renderer) and counts what the windows drew: the
  ///   quads sent to the device context and the surfaces, vertexes and indexes of the model. The gui, the model and the
  ///   device context belong to the guis of the hud (not owned) and must outlive the adapter
  /// </summary>
  TD3HudGuiAdapter = class(TInterfacedObject, ID3HudGui)
  strict private
    FGui: TGuiUserInterface;
    FModel: TD3GuiModel;
    FDevice: TD3GuiModelDeviceContext;
    FRedraws: Integer;
    FLastQuads: Integer;
    FLastSurfaces: Integer;
    FLastVerts: Integer;
    FLastIndexes: Integer;
  public
    /// <summary>EArgumentNilException when one of them is nil</summary>
    constructor Create(const AGui: TGuiUserInterface; const AModel: TD3GuiModel;
      const ADevice: TD3GuiModelDeviceContext);
    /// <inheritdoc/>
    procedure SetStateString(const AName, AValue: AnsiString);
    /// <inheritdoc/>
    procedure SetStateInt(const AName: AnsiString; const AValue: Integer);
    /// <inheritdoc/>
    procedure SetStateBool(const AName: AnsiString; const AValue: Boolean);
    /// <inheritdoc/>
    procedure SetStateFloat(const AName: AnsiString; const AValue: Single);
    /// <inheritdoc/>
    function GetStateString(const AName: AnsiString): AnsiString;
    /// <inheritdoc/>
    procedure HandleNamedEvent(const AEventName: AnsiString);
    /// <inheritdoc/>
    procedure StateChanged(const ATime: Integer);
    /// <inheritdoc/>
    function Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
    /// <inheritdoc/>
    function IsInteractive: Boolean;
    /// <inheritdoc/>
    function HandleEvent(const AEventType, AValue, AValue2, ATime: Integer; out AUpdateVisuals: Boolean): AnsiString;
    /// <inheritdoc/>
    procedure Trigger(const ATime: Integer);
    /// <inheritdoc/>
    procedure Redraw(const ATime: Integer);
    /// <inheritdoc/>
    function SaveState: TBytes;
    /// <inheritdoc/>
    function RestoreState(const AData: TBytes): Boolean;
    /// <summary>
    ///   The text of a window of the gui (a draw window found by its name, case-insensitive) as the last redraw
    ///   evaluated it; empty if there is no such window
    /// </summary>
    function WindowText(const AWindowName: AnsiString): AnsiString;
    /// <summary>The gui</summary>
    property Gui: TGuiUserInterface read FGui;
    /// <summary>The redraws</summary>
    property Redraws: Integer read FRedraws;
    /// <summary>The quads the last redraw sent to the device context</summary>
    property LastQuads: Integer read FLastQuads;
    /// <summary>The surfaces of the gui model after the last redraw</summary>
    property LastSurfaces: Integer read FLastSurfaces;
    /// <summary>The vertexes of the gui model after the last redraw</summary>
    property LastVerts: Integer read FLastVerts;
    /// <summary>The indexes of the gui model after the last redraw</summary>
    property LastIndexes: Integer read FLastIndexes;
  end;

implementation

uses
  System.Classes, DelphiDoom.Gui.Window, DelphiDoom.Gui.Window.Keys, DelphiDoom.Gui.SaveStream;

{ TD3HudGuiAdapter }

constructor TD3HudGuiAdapter.Create(const AGui: TGuiUserInterface; const AModel: TD3GuiModel;
  const ADevice: TD3GuiModelDeviceContext);
begin
  inherited Create;
  if not Assigned(AGui) then
    raise EArgumentNilException.Create('AGui');
  if not Assigned(AModel) then
    raise EArgumentNilException.Create('AModel');
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create('ADevice');
  FGui := AGui;
  FModel := AModel;
  FDevice := ADevice;
end;

procedure TD3HudGuiAdapter.SetStateString(const AName, AValue: AnsiString);
begin
  FGui.SetStateString(AName, AValue);
end;

procedure TD3HudGuiAdapter.SetStateInt(const AName: AnsiString; const AValue: Integer);
begin
  FGui.SetStateInt(AName, AValue);
end;

procedure TD3HudGuiAdapter.SetStateBool(const AName: AnsiString; const AValue: Boolean);
begin
  FGui.SetStateBool(AName, AValue);
end;

procedure TD3HudGuiAdapter.SetStateFloat(const AName: AnsiString; const AValue: Single);
begin
  FGui.SetStateFloat(AName, AValue);
end;

function TD3HudGuiAdapter.GetStateString(const AName: AnsiString): AnsiString;
begin
  Result := FGui.GetStateString(AName);
end;

procedure TD3HudGuiAdapter.HandleNamedEvent(const AEventName: AnsiString);
begin
  FGui.HandleNamedEvent(AEventName);
end;

procedure TD3HudGuiAdapter.StateChanged(const ATime: Integer);
begin
  FGui.StateChanged(ATime, False);
end;

function TD3HudGuiAdapter.Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
begin
  Result := FGui.Activate(AActivate, ATime);
end;

function TD3HudGuiAdapter.IsInteractive: Boolean;
begin
  Result := FGui.Interactive;
end;

function TD3HudGuiAdapter.HandleEvent(const AEventType, AValue, AValue2, ATime: Integer;
  out AUpdateVisuals: Boolean): AnsiString;
begin
  AUpdateVisuals := False;
  Result := FGui.HandleEvent(TGuiSysEvent.Make(AEventType, AValue, AValue2), ATime, AUpdateVisuals);
end;

procedure TD3HudGuiAdapter.Trigger(const ATime: Integer);
begin
  FGui.Trigger(ATime);
end;

procedure TD3HudGuiAdapter.Redraw(const ATime: Integer);
var
  LBefore: Integer;
begin
  FModel.Clear;
  LBefore := FDevice.DrawCalls;
  FGui.Redraw(ATime);
  Inc(FRedraws);
  FLastQuads := FDevice.DrawCalls - LBefore;
  FLastSurfaces := FModel.NumSurfaces;
  FLastVerts := FModel.NumVerts;
  FLastIndexes := FModel.NumIndexes;
end;

function TD3HudGuiAdapter.SaveState: TBytes;
var
  LStream: TBytesStream;
  LWriter: TGuiSaveWriter;
begin
  LStream := TBytesStream.Create;
  try
    LWriter := TGuiSaveWriter.Create(LStream);
    try
      FGui.WriteToSaveGame(LWriter);
    finally
      LWriter.Free;
    end;
    Result := Copy(LStream.Bytes, 0, LStream.Size);
  finally
    LStream.Free;
  end;
end;

function TD3HudGuiAdapter.RestoreState(const AData: TBytes): Boolean;
var
  LStream: TBytesStream;
  LReader: TGuiSaveReader;
begin
  LStream := TBytesStream.Create(AData);
  try
    LReader := TGuiSaveReader.Create(LStream);
    try
      try
        FGui.ReadFromSaveGame(LReader);
        // the block is the whole gui: bytes left over are a gui of another file
        Result := LStream.Position = LStream.Size;
      except
        on EGuiSaveException do
          Result := False;
      end;
    finally
      LReader.Free;
    end;
  finally
    LStream.Free;
  end;
end;

function TD3HudGuiAdapter.WindowText(const AWindowName: AnsiString): AnsiString;
var
  LWindow: TGuiWindow;
  LSimple: Boolean;
begin
  Result := '';
  if not Assigned(FGui.Desktop) then
    Exit;
  LWindow := FGui.Desktop.FindDrawWindow(AWindowName, LSimple);
  if Assigned(LWindow) then
    Result := LWindow.Text.Value;
end;

end.

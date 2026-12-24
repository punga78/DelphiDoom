{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the guis and the screen of the        }
{  session                                                                     }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SessionGuis;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf, DelphiDoom.Gui.Regs.Intf,
  DelphiDoom.Gui.Manager, DelphiDoom.Gui.UserInterface, DelphiDoom.D3Render.GuiModel,
  DelphiDoom.D3Render.GuiModelDeviceContext, DelphiDoom.D3Host.SessionMenu.Intf, DelphiDoom.Doom3.GuiLog,
  DelphiDoom.Doom3.GuiMaterials, DelphiDoom.Doom3.SessionScreen.Types;

type
  /// <summary>The declarations, asked when the first gui is read (the manager does not exist before Init)</summary>
  TD3DeclFinderSource = reference to function: IDeclFinder;

  /// <summary>
  ///   The guis of the session and the screen they are drawn on: a manager of the guis (uiManager) of its own on the
  ///   file system of the game, with the tables of the declarations and the dictionary of strings/english.lang, whose
  ///   device context fills a 2D gui model of the renderer (tr.guiModel, without OpenGL). <c>BeginFrame</c> clears the
  ///   model, <c>EndFrame</c> counts what was drawn by kind. What the guis print goes to a log of their own (not to the
  ///   warnings of the engine)
  /// </summary>
  TD3SessionGuis = class(TInterfacedObject, ID3SessionGuis, ID3SessionScreen)
  strict private
    FLog: TD3GuiLog;
    FLogRef: IInterface;
    FMaterials: TD3GuiMaterials;
    FMaterialsRef: IInterface;
    FModel: TD3GuiModel;
    FDevice: TD3GuiModelDeviceContext;
    FDeviceRef: IInterface;
    FFiles: IIdLibFileSystem;
    FDeclarations: TD3DeclFinderSource;
    FLanguage: IGuiLanguage;
    FManager: TGuiUserInterfaceManager;
    FAdapters: TDictionary<TGuiUserInterface, ID3SessionGui>;
    FStats: TList<TD3SessionScreenStats>;
    FQuadsAtStart: Integer;
    FUpdates: Integer;
    function Manager: TGuiUserInterfaceManager;
    function FrameDigest(out AMaterials: Integer): UInt64;
    function GetStats: TArray<TD3SessionScreenStats>;
  public
    /// <summary>EArgumentNilException when the file system or the source of the declarations are nil</summary>
    constructor Create(const AFiles: IIdLibFileSystem; const ADeclarations: TD3DeclFinderSource);
    destructor Destroy; override;
    { ID3SessionGuis }
    /// <summary>FindGui( name, true, false, true ) of the manager; the same adapter for the same gui</summary>
    function FindGui(const AName: AnsiString): ID3SessionGui;
    /// <summary>CheckGui of the manager</summary>
    function CheckGui(const AName: AnsiString): Boolean;
    { ID3SessionScreen }
    /// <summary>Clears the gui model</summary>
    procedure BeginFrame;
    /// <summary>Counts the gui model under the kind of what was drawn</summary>
    procedure EndFrame(const AWhat: AnsiString);
    /// <summary>common->GetLanguageDict()->GetString of the dictionary of the guis</summary>
    function LanguageString(const AId: AnsiString): AnsiString;
    /// <summary>The screen updates by kind, in the order of their first update</summary>
    property Stats: TArray<TD3SessionScreenStats> read GetStats;
    /// <summary>All the screen updates</summary>
    property Updates: Integer read FUpdates;
    /// <summary>What the guis printed</summary>
    property Log: TD3GuiLog read FLog;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Gui.Cvars.Intf, DelphiDoom.Gui.Cvars, DelphiDoom.Gui.DeviceContext.Intf,
  DelphiDoom.Models.Static.Types, DelphiDoom.D3Render.GuiModel.Types, DelphiDoom.OpenGl.Recorder.Fnv,
  DelphiDoom.Doom3.GuiLanguage, DelphiDoom.Doom3.GuiTables, DelphiDoom.Doom3.SessionGui;

const
  // tr.defaultMaterial
  DEFAULT_MATERIAL = '_default';
  // the digest reads positions and texture coordinates in hundredths: x87 and SSE may differ in the last bit
  DIGEST_SCALE = 100.0;

constructor TD3SessionGuis.Create(const AFiles: IIdLibFileSystem; const ADeclarations: TD3DeclFinderSource);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  if not Assigned(ADeclarations) then
    raise EArgumentNilException.Create('ADeclarations');
  FLog := TD3GuiLog.Create;
  FLogRef := FLog;
  FMaterials := TD3GuiMaterials.Create;
  FMaterialsRef := FMaterials;
  FModel := TD3GuiModel.Create(FMaterials.FindMaterial(DEFAULT_MATERIAL));
  FDevice := TD3GuiModelDeviceContext.Create(FModel);
  FDeviceRef := FDevice;
  FFiles := AFiles;
  FDeclarations := ADeclarations;
  FAdapters := TDictionary<TGuiUserInterface, ID3SessionGui>.Create;
  FStats := TList<TD3SessionScreenStats>.Create;
end;

destructor TD3SessionGuis.Destroy;
begin
  FStats.Free;
  // the adapters do not own their guis: they go before the manager that frees them
  FAdapters.Free;
  FManager.Free;
  FDeviceRef := nil;
  FModel.Free;
  inherited Destroy;
end;

function TD3SessionGuis.Manager: TGuiUserInterfaceManager;
var
  LCvars: IGuiCvars;
  LSurface: IGuiDeviceContext;
begin
  // made at the first gui: the declarations of the tables exist only after idCommon::Init
  if not Assigned(FManager) then
  begin
    LSurface := FDevice;
    LCvars := TGuiCvarSet.Create;
    FLanguage := TD3GuiLanguage.Create(FFiles, FLog);
    FManager := TGuiUserInterfaceManager.Create(FFiles, FLog, LSurface, FMaterials, LCvars, nil, nil, FLanguage,
      TD3GuiTables.Create(FDeclarations()));
    FManager.Init;
  end;
  Result := FManager;
end;

function TD3SessionGuis.FindGui(const AName: AnsiString): ID3SessionGui;
var
  LGui: TGuiUserInterface;
begin
  Result := nil;
  LGui := Manager.FindGui(AName, True, False, True);
  if not Assigned(LGui) then
    Exit;
  if not FAdapters.TryGetValue(LGui, Result) then
  begin
    Result := TD3SessionGui.Create(LGui);
    FAdapters.Add(LGui, Result);
  end;
end;

function TD3SessionGuis.CheckGui(const AName: AnsiString): Boolean;
begin
  Result := Manager.CheckGui(AName);
end;

function TD3SessionGuis.LanguageString(const AId: AnsiString): AnsiString;
begin
  Manager;
  Result := FLanguage.GetString(AId);
end;

procedure TD3SessionGuis.BeginFrame;
begin
  FModel.Clear;
  FQuadsAtStart := FDevice.DrawCalls;
end;

function TD3SessionGuis.FrameDigest(out AMaterials: Integer): UInt64;
var
  LNames: TList<AnsiString>;
  LSurface: TD3GuiModelSurface;
  LVert: TStaticDrawVert;
  LName: AnsiString;
  LSurfaceIndex: Integer;
  LIndex: Integer;
  LValue: Integer;
  LComponent: Integer;
begin
  Result := TGlFnv.Start;
  LNames := TList<AnsiString>.Create;
  try
    for LSurfaceIndex := 0 to FModel.NumSurfaces - 1 do
    begin
      LSurface := FModel.Surfaces[LSurfaceIndex];
      LName := '';
      if Assigned(LSurface.Material) then
        LName := LSurface.Material.GetName;
      if not LNames.Contains(LName) then
        LNames.Add(LName);
      Result := TGlFnv.UpdateText(Result, string(LName));
      for LComponent := 0 to 3 do
      begin
        LValue := Round(LSurface.Color[LComponent] * DIGEST_SCALE);
        Result := TGlFnv.UpdateBuffer(Result, @LValue, SizeOf(LValue));
      end;
      for LIndex := LSurface.FirstVert to LSurface.FirstVert + LSurface.NumVerts - 1 do
      begin
        LVert := FModel.Verts[LIndex];
        LValue := Round(LVert.Xyz.X * DIGEST_SCALE);
        Result := TGlFnv.UpdateBuffer(Result, @LValue, SizeOf(LValue));
        LValue := Round(LVert.Xyz.Y * DIGEST_SCALE);
        Result := TGlFnv.UpdateBuffer(Result, @LValue, SizeOf(LValue));
        LValue := Round(LVert.St.X * DIGEST_SCALE);
        Result := TGlFnv.UpdateBuffer(Result, @LValue, SizeOf(LValue));
        LValue := Round(LVert.St.Y * DIGEST_SCALE);
        Result := TGlFnv.UpdateBuffer(Result, @LValue, SizeOf(LValue));
        Result := TGlFnv.UpdateBuffer(Result, @LVert.Color, SizeOf(LVert.Color));
      end;
      for LIndex := LSurface.FirstIndex to LSurface.FirstIndex + LSurface.NumIndexes - 1 do
      begin
        LValue := FModel.Indexes[LIndex];
        Result := TGlFnv.UpdateBuffer(Result, @LValue, SizeOf(LValue));
      end;
    end;
    AMaterials := LNames.Count;
  finally
    LNames.Free;
  end;
end;

procedure TD3SessionGuis.EndFrame(const AWhat: AnsiString);
var
  LIndex: Integer;
  LStats: TD3SessionScreenStats;
  LFound: Integer;
begin
  Inc(FUpdates);
  LFound := -1;
  for LIndex := 0 to FStats.Count - 1 do
    if FStats[LIndex].What = AWhat then
      LFound := LIndex;
  if LFound < 0 then
  begin
    LStats := Default(TD3SessionScreenStats);
    LStats.What := AWhat;
    FStats.Add(LStats);
    LFound := FStats.Count - 1;
  end;
  LStats := FStats[LFound];
  Inc(LStats.Frames);
  LStats.Quads := FDevice.DrawCalls - FQuadsAtStart;
  Inc(LStats.TotalQuads, LStats.Quads);
  LStats.Surfaces := FModel.NumSurfaces;
  LStats.Verts := FModel.NumVerts;
  LStats.Indexes := FModel.NumIndexes;
  LStats.Digest := FrameDigest(LStats.Materials);
  FStats[LFound] := LStats;
end;

function TD3SessionGuis.GetStats: TArray<TD3SessionScreenStats>;
begin
  Result := FStats.ToArray;
end;

end.

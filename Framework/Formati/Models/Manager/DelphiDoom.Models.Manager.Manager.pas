{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - the model manager (idRenderModelManager)    }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software):                          }
{  renderer\ModelManager.cpp (idRenderModelManagerLocal). Copyright (C)        }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,    }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Manager.Manager;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.Models.Source.Intf,
  DelphiDoom.Models.Manager.Intf;

type
  /// <summary>
  ///   The list of the models by name: it finds a model (loading it by the loader of its
  ///   extension), keeps the default, beam and sprite models, reloads what changed and purges
  ///   what a level did not use. No renderer: no vertex caches, entity definitions or world.
  ///   Not ported: the console commands (listModels, printModel, touchModel), the precache
  ///   commands and the memory report. Replaces the global <c>renderModelManager</c>: whoever
  ///   needs it receives the interface.
  /// </summary>
  TRenderModelManager = class(TInterfacedObject, IRenderModelManager)
  strict private
    FSource: IModelFileSource;
    FLoaders: IRenderModelLoaderTable;
    FLog: IIdLibLog;
    FModels: TList<IRenderModel>;
    FIndex: TDictionary<string, IRenderModel>;
    FDefaultModel: IRenderModel;
    FBeamModel: IRenderModel;
    FSpriteModel: IRenderModel;
    FInsideLevelLoad: Boolean;
    function GetModel(const AName: AnsiString; const ACreateIfNotFound: Boolean): IRenderModel;
    procedure RebuildIndex;
    class function ExtensionOf(const AName: string): string; static;
  public
    /// <summary>
    ///   The source gives the time stamps for ReloadModels; the loaders know the extensions.
    ///   The log is optional.
    /// </summary>
    constructor Create(const ASource: IModelFileSource; const ALoaders: IRenderModelLoaderTable;
      const ALog: IIdLibLog);
    destructor Destroy; override;
    /// <summary>
    /// Creates and lists the built-in models _DEFAULT, _BEAM and _SPRITE (positions 0, 1 and 2),
    /// marks each as referenced and leaves the level-load state off.
    /// </summary>
    /// <remarks>It does not clear an existing list: call Shutdown first when initialising again.</remarks>
    procedure Init;
    /// <summary>Empties the list and its name index and releases the three built-in models.</summary>
    procedure Shutdown;
    /// <summary>
    /// Returns the listed model of that name (case ignored), reloading it if purged and marking it
    /// referenced by the current level; otherwise creates and lists it with the loader chosen by
    /// the file extension.
    /// </summary>
    /// <remarks>
    /// An extension with no loader gives a warning and a default cube listed under that name. A file
    /// the loader cannot read gives a default cube too.
    /// </remarks>
    /// <returns>The model; nil only for an empty name.</returns>
    function FindModel(const AName: AnsiString): IRenderModel;
    /// <summary>
    /// Like FindModel, but never gives a stand-in: when the extension has no loader or the file
    /// cannot be loaded, the result is nil and nothing is added to the list.
    /// </summary>
    function CheckModel(const AName: AnsiString): IRenderModel;
    /// <summary>Returns the _DEFAULT model made by Init (nil before Init and after Shutdown).</summary>
    function DefaultModel: IRenderModel;
    /// <summary>
    /// Appends the model to the list and indexes it by its lower-cased name. A model with the same
    /// name added earlier stays in the list but the new one is the one that lookups find.
    /// </summary>
    procedure AddModel(const AModel: IRenderModel);
    /// <summary>
    /// Removes the model from the list and rebuilds the name index. A model that is not listed is
    /// ignored. Unlike FreeModel it accepts the built-in models.
    /// </summary>
    procedure RemoveModel(const AModel: IRenderModel);
    /// <summary>Removes the model from the list; a nil model is ignored.</summary>
    /// <exception cref="EModelsException">The model is the default, beam or sprite model.</exception>
    procedure FreeModel(const AModel: IRenderModel);
    /// <summary>
    /// Reloads every reloadable model after the default one (position 0).
    /// </summary>
    /// <param name="AForceAll">True reloads all of them; False only those whose file now has a newer
    /// time stamp than the loaded data, skipping files that cannot be read.</param>
    procedure ReloadModels(const AForceAll: Boolean);
    /// <summary>
    /// Starts a level load: clears the referenced flag of every model so the load can mark the ones
    /// it needs.
    /// </summary>
    /// <param name="APurgeAll">True also purges every reloadable model first.</param>
    procedure BeginLevelLoad(const APurgeAll: Boolean);
    /// <summary>
    /// Ends the level load: purges the loaded reloadable models the level did not reference, then
    /// loads the referenced reloadable ones that are purged.
    /// </summary>
    /// <returns>Purged: models purged now; Kept: all the others; Loaded: models read again.</returns>
    function EndLevelLoad: TLevelLoadCounts;
    /// <summary>Number of entries in the model list, duplicates of a name included.</summary>
    function NumModels: Integer;
    /// <summary>The entry at AIndex of the list (zero-based, insertion order); out of range raises the list's range exception.</summary>
    function GetModelAt(const AIndex: Integer): IRenderModel;
    /// <summary>True between BeginLevelLoad and EndLevelLoad; Init resets it to False.</summary>
    function InsideLevelLoad: Boolean;
  end;

implementation

uses
  DelphiDoom.Models.Types,
  DelphiDoom.Models.Static.DefaultModel,
  DelphiDoom.Models.Manager.Model;

resourcestring
  SModelManagerFreeDefault = 'idRenderModelManager::FreeModel: can''t free the default model';
  SModelManagerFreeBeam = 'idRenderModelManager::FreeModel: can''t free the beam model';
  SModelManagerFreeSprite = 'idRenderModelManager::FreeModel: can''t free the sprite model';

const
  DEFAULT_MODEL_NAME = '_DEFAULT';
  BEAM_MODEL_NAME = '_BEAM';
  SPRITE_MODEL_NAME = '_SPRITE';

{ TRenderModelManager }

constructor TRenderModelManager.Create(const ASource: IModelFileSource; const ALoaders: IRenderModelLoaderTable;
  const ALog: IIdLibLog);
begin
  inherited Create;
  FSource := ASource;
  FLoaders := ALoaders;
  FLog := ALog;
  FModels := TList<IRenderModel>.Create;
  FIndex := TDictionary<string, IRenderModel>.Create;
end;

destructor TRenderModelManager.Destroy;
begin
  FIndex.Free;
  FModels.Free;
  inherited Destroy;
end;

class function TRenderModelManager.ExtensionOf(const AName: string): string;
var
  LDot: Integer;
begin
  LDot := LastDelimiter('.', AName);
  if LDot = 0 then
    Result := ''
  else
    Result := Copy(AName, LDot + 1, MaxInt);
end;

procedure TRenderModelManager.Init;
begin
  FInsideLevelLoad := False;
  // create a default model
  FDefaultModel := TRenderModel.CreateFixed(DEFAULT_MODEL_NAME, rmkDefault,
    TStaticDefaultModel.Build(DEFAULT_MODEL_NAME), True);
  FDefaultModel.LevelLoadReferenced := True;
  AddModel(FDefaultModel);
  // create the beam model
  FBeamModel := TRenderModel.CreateFixed(BEAM_MODEL_NAME, rmkBeam, TStaticDefaultModel.BuildEmpty(BEAM_MODEL_NAME), False);
  FBeamModel.LevelLoadReferenced := True;
  AddModel(FBeamModel);
  FSpriteModel := TRenderModel.CreateFixed(SPRITE_MODEL_NAME, rmkSprite,
    TStaticDefaultModel.BuildEmpty(SPRITE_MODEL_NAME), False);
  FSpriteModel.LevelLoadReferenced := True;
  AddModel(FSpriteModel);
end;

procedure TRenderModelManager.Shutdown;
begin
  FModels.Clear;
  FIndex.Clear;
  FDefaultModel := nil;
  FBeamModel := nil;
  FSpriteModel := nil;
end;

procedure TRenderModelManager.RebuildIndex;
var
  LModel: IRenderModel;
begin
  FIndex.Clear;
  // the newest model of a name is found first (the hash chain starts with the last one added)
  for LModel in FModels do
    FIndex.AddOrSetValue(LowerCase(string(LModel.Name)), LModel);
end;

function TRenderModelManager.GetModel(const AName: AnsiString; const ACreateIfNotFound: Boolean): IRenderModel;
var
  LCanonical, LExtension: string;
  LLoader: IRenderModelLoader;
begin
  if AName = '' then
    Exit(nil);
  LCanonical := LowerCase(string(AName));
  // see if it is already present
  if FIndex.TryGetValue(LCanonical, Result) then
  begin
    if not Result.IsLoaded then
      // reload it if it was purged
      Result.LoadModel;
    // else if inside a level load and not referenced the original touches the materials: no materials here
    Result.LevelLoadReferenced := True;
    Exit;
  end;

  // see if we can load it: which loader depends on the extension
  LExtension := ExtensionOf(LCanonical);
  LLoader := FLoaders.Find(LExtension);
  if not Assigned(LLoader) then
  begin
    if (LExtension <> '') and Assigned(FLog) then
      FLog.Warning(Format('unknown model type ''%s''', [LCanonical]));
    if not ACreateIfNotFound then
      Exit(nil);
    Result := TRenderModel.CreateFixed(AName, rmkStatic, TStaticDefaultModel.Build(string(AName)), True);
  end
  else
    Result := TRenderModel.Create(AName, LLoader);
  Result.LevelLoadReferenced := True;
  if (not ACreateIfNotFound) and Result.IsDefaultModel then
    Exit(nil);
  AddModel(Result);
end;

function TRenderModelManager.FindModel(const AName: AnsiString): IRenderModel;
begin
  Result := GetModel(AName, True);
end;

function TRenderModelManager.CheckModel(const AName: AnsiString): IRenderModel;
begin
  Result := GetModel(AName, False);
end;

function TRenderModelManager.DefaultModel: IRenderModel;
begin
  Result := FDefaultModel;
end;

procedure TRenderModelManager.AddModel(const AModel: IRenderModel);
begin
  FModels.Add(AModel);
  FIndex.AddOrSetValue(LowerCase(string(AModel.Name)), AModel);
end;

procedure TRenderModelManager.RemoveModel(const AModel: IRenderModel);
var
  LIndex: Integer;
begin
  LIndex := FModels.IndexOf(AModel);
  if LIndex < 0 then
    Exit;
  FModels.Delete(LIndex);
  RebuildIndex;
end;

procedure TRenderModelManager.FreeModel(const AModel: IRenderModel);
begin
  if not Assigned(AModel) then
    Exit;
  if AModel = FDefaultModel then
    raise EModelsException.Create(SModelManagerFreeDefault);
  if AModel = FBeamModel then
    raise EModelsException.Create(SModelManagerFreeBeam);
  if AModel = FSpriteModel then
    raise EModelsException.Create(SModelManagerFreeSprite);
  RemoveModel(AModel);
end;

procedure TRenderModelManager.ReloadModels(const AForceAll: Boolean);
var
  LIndex: Integer;
  LModel: IRenderModel;
  LData: AnsiString;
  LTimeStamp: Int64;
begin
  // skip the default model at index 0
  for LIndex := 1 to FModels.Count - 1 do
  begin
    LModel := FModels[LIndex];
    if not LModel.IsReloadable then
      Continue;
    if not AForceAll then
    begin
      // check timestamp
      if not FSource.ReadFile(LModel.Name, LData, LTimeStamp) then
        Continue;
      if LTimeStamp <= LModel.TimeStamp then
        Continue;
    end;
    LModel.LoadModel;
  end;
end;

procedure TRenderModelManager.BeginLevelLoad(const APurgeAll: Boolean);
var
  LModel: IRenderModel;
begin
  FInsideLevelLoad := True;
  for LModel in FModels do
  begin
    if APurgeAll and LModel.IsReloadable then
      LModel.PurgeModel;
    LModel.LevelLoadReferenced := False;
  end;
end;

function TRenderModelManager.EndLevelLoad: TLevelLoadCounts;
var
  LModel: IRenderModel;
begin
  FInsideLevelLoad := False;
  Result := Default(TLevelLoadCounts);
  // purge any models not touched
  for LModel in FModels do
    if (not LModel.LevelLoadReferenced) and LModel.IsLoaded and LModel.IsReloadable then
    begin
      Inc(Result.Purged);
      LModel.PurgeModel;
    end
    else
      Inc(Result.Kept);
  // load any new ones
  for LModel in FModels do
    if LModel.LevelLoadReferenced and (not LModel.IsLoaded) and LModel.IsReloadable then
    begin
      Inc(Result.Loaded);
      LModel.LoadModel;
    end;
end;

function TRenderModelManager.NumModels: Integer;
begin
  Result := FModels.Count;
end;

function TRenderModelManager.GetModelAt(const AIndex: Integer): IRenderModel;
begin
  Result := FModels[AIndex];
end;

function TRenderModelManager.InsideLevelLoad: Boolean;
begin
  Result := FInsideLevelLoad;
end;

end.

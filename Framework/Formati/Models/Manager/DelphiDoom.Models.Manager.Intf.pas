{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - the model manager: contracts                }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\ModelManager.h  }
{  and ModelManager.cpp. Copyright (C) 1999-2011 id Software LLC, a ZeniMax    }
{  Media company. This unit is derived from the Doom 3 GPL source code and is  }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Manager.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Md5.Intf,
  DelphiDoom.Models.Static.Intf;

type
  /// <summary>The kind of a model that the manager keeps</summary>
  TRenderModelKind = (
    /// <summary>The default cube (also the model that stands for a missing file of an unknown type)</summary>
    rmkDefault,
    /// <summary>"_BEAM": drawn by the renderer, no data here</summary>
    rmkBeam,
    /// <summary>"_SPRITE": drawn by the renderer, no data here</summary>
    rmkSprite,
    /// <summary>ASE, LWO, MA, MD3: a list of surfaces (idRenderModelStatic)</summary>
    rmkStatic,
    /// <summary>md5mesh: joints, meshes and weights (idRenderModelMD5)</summary>
    rmkMd5);

  /// <summary>What a loader gives for a file</summary>
  TRenderModelData = record
    /// <summary>The surfaces, nil for an md5mesh</summary>
    Static: IStaticModel;
    /// <summary>The md5 model, nil for a static model</summary>
    Md5: IMd5Model;
    /// <summary>The time stamp of the file the data was read from</summary>
    TimeStamp: Int64;
    /// <summary>The file could not be loaded: <c>Static</c> is the default cube (MakeDefaultModel)</summary>
    Defaulted: Boolean;
  end;

  /// <summary>Reads the file of a model: one loader per kind of file, chosen by the extension</summary>
  IRenderModelLoader = interface
    /// <summary>
    /// The kind of model this loader produces (rmkStatic or rmkMd5); a model created from the loader
    /// takes it as its own kind.
    /// </summary>
    ['{B2D7F450-1E83-4A69-9C14-6A0E58D3B7F1}']
    function GetKind: TRenderModelKind;
    /// <summary>
    ///   Loads the file. A file that is missing or damaged is not an exception: the answer is
    ///   the default cube (<c>Defaulted</c> True) and a warning goes to the log, as the original does.
    /// </summary>
    function Load(const AName: AnsiString): TRenderModelData;
    /// <summary>The kind of model the loader builds, fixed for the life of the loader.</summary>
    property Kind: TRenderModelKind read GetKind;
  end;

  /// <summary>The loaders by the extension of the file (the dispatch of GetModel by extension)</summary>
  IRenderModelLoaderTable = interface
    ['{0E5D2B97-6A41-4F83-B9C6-D3187F52A0E4}']
    /// <summary>Registers the loader of an extension without the dot (ignoring case); a second one replaces the first</summary>
    procedure Register(const AExtension: string; const ALoader: IRenderModelLoader);
    /// <summary>The loader of an extension (with or without the dot), nil if none</summary>
    function Find(const AExtension: string): IRenderModelLoader;
  end;

  /// <summary>A model in the manager (idRenderModel as the manager sees it)</summary>
  IRenderModel = interface
    /// <summary>Getter of Name: the file name the model was created with, case as given.</summary>
    ['{4C9E1A83-7D50-4B26-A3F8-E15B02D96C74}']
    function GetName: AnsiString;
    /// <summary>Getter of Kind: fixed at creation, the built-in models report rmkDefault, rmkBeam or rmkSprite.</summary>
    function GetKind: TRenderModelKind;
    /// <summary>Getter of Static: nil when the model is purged or has no surfaces (md5 data).</summary>
    function GetStatic: IStaticModel;
    /// <summary>Getter of Md5: nil when the model is purged or does not come from a loader.</summary>
    function GetMd5: IMd5Model;
    /// <summary>Getter of IsDefaultModel: True for the default cube, also when it stands for a failed load.</summary>
    function GetIsDefaultModel: Boolean;
    /// <summary>Getter of IsLoaded: False only between PurgeModel and the next LoadModel.</summary>
    function GetIsLoaded: Boolean;
    /// <summary>Getter of IsReloadable: True when a loader is attached; the built-in models are not.</summary>
    function GetIsReloadable: Boolean;
    /// <summary>Getter of TimeStamp: the time stamp of the last file read, 0 if there is no loader.</summary>
    function GetTimeStamp: Int64;
    /// <summary>Getter of LevelLoadReferenced.</summary>
    function GetLevelLoadReferenced: Boolean;
    /// <summary>Setter of LevelLoadReferenced: the manager clears it on BeginLevelLoad and sets it on lookup.</summary>
    procedure SetLevelLoadReferenced(const AValue: Boolean);
    /// <summary>The name the model was registered under; the manager matches it ignoring case.</summary>
    property Name: AnsiString read GetName;
    /// <summary>Which of the model kinds this is; decides which of Static and Md5 can be non-nil.</summary>
    property Kind: TRenderModelKind read GetKind;
    /// <summary>The surfaces of a static model or of the default cube, nil otherwise or when purged</summary>
    property Static: IStaticModel read GetStatic;
    /// <summary>The md5 model, nil otherwise or when purged</summary>
    property Md5: IMd5Model read GetMd5;
    /// <summary>IsDefaultModel: the file could not be loaded or this is the default model</summary>
    property IsDefaultModel: Boolean read GetIsDefaultModel;
    /// <summary>IsLoaded: not purged</summary>
    property IsLoaded: Boolean read GetIsLoaded;
    /// <summary>The model comes from a file that can be read again</summary>
    property IsReloadable: Boolean read GetIsReloadable;
    /// <summary>
    /// Time stamp reported by the file source when the data was last read; 0 for models without a
    /// loader. ReloadModels compares it with the current stamp of the file.
    /// </summary>
    property TimeStamp: Int64 read GetTimeStamp;
    /// <summary>IsLevelLoadReferenced: the level that is loading uses the model</summary>
    property LevelLoadReferenced: Boolean read GetLevelLoadReferenced write SetLevelLoadReferenced;
    /// <summary>LoadModel: reads the file again (a purged model comes back)</summary>
    procedure LoadModel;
    /// <summary>PurgeModel: forgets the data, the name stays</summary>
    procedure PurgeModel;
  end;

  /// <summary>What a level load did to the models (EndLevelLoad)</summary>
  TLevelLoadCounts = record
    Purged: Integer;
    Kept: Integer;
    Loaded: Integer;
  end;

  /// <summary>The models of the game by name (idRenderModelManager) without the renderer</summary>
  IRenderModelManager = interface
    ['{8F3A6D12-95C0-4E7B-B2D1-0A47C6E83F59}']
    /// <summary>
    ///   Init: the default, beam and sprite models are the first three of the list and are always
    ///   referenced by the level
    /// </summary>
    procedure Init;
    /// <summary>Shutdown: forgets every model</summary>
    procedure Shutdown;
    /// <summary>
    ///   FindModel: the model of that name, loaded if it was not; a name that cannot be loaded
    ///   gives the model that stands for it (a default cube). An empty name is nil.
    /// </summary>
    function FindModel(const AName: AnsiString): IRenderModel;
    /// <summary>CheckModel: as FindModel but nil if the model would be a default one</summary>
    function CheckModel(const AName: AnsiString): IRenderModel;
    /// <summary>The built-in default cube created by Init; nil before Init and after Shutdown.</summary>
    function DefaultModel: IRenderModel;
    /// <summary>AddModel: puts a model of the caller in the list (a second one with the same name is searched after the first)</summary>
    procedure AddModel(const AModel: IRenderModel);
    /// <summary>RemoveModel: takes a model out of the list</summary>
    procedure RemoveModel(const AModel: IRenderModel);
    /// <summary>
    ///   FreeModel: the model goes out of the list; the default, beam and sprite models cannot be
    ///   freed (EModelsException)
    /// </summary>
    procedure FreeModel(const AModel: IRenderModel);
    /// <summary>
    ///   ReloadModels: the reloadable models are read again, all of them or those whose file is
    ///   newer than the data (the default, beam and sprite models stay)
    /// </summary>
    procedure ReloadModels(const AForceAll: Boolean);
    /// <summary>BeginLevelLoad: nothing is referenced by the new level; AAll purges every reloadable model (com_purgeAll)</summary>
    procedure BeginLevelLoad(const APurgeAll: Boolean);
    /// <summary>EndLevelLoad: the models that the level did not touch are purged, the ones it did and are purged are loaded</summary>
    function EndLevelLoad: TLevelLoadCounts;
    /// <summary>How many models are in the list, the three built-in ones included once Init has run.</summary>
    function NumModels: Integer;
    /// <summary>
    /// The model at a position of the list, in insertion order.
    /// </summary>
    /// <param name="AIndex">Zero-based, below NumModels; otherwise the list raises a range exception.</param>
    function GetModelAt(const AIndex: Integer): IRenderModel;
    /// <summary>True from BeginLevelLoad until EndLevelLoad (or Init) clears it.</summary>
    function InsideLevelLoad: Boolean;
  end;

implementation

end.

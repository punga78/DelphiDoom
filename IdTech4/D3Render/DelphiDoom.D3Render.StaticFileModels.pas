{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the static models found by file name      }
{                                                                              }
{  The ".ase", ".lwo" and ".ma" branch of idRenderModelManagerLocal::GetModel  }
{  (renderer\ModelManager.cpp): one idRenderModelStatic for every name, read   }
{  by InitFromFile, the default cube for a file that cannot be read. Based on  }
{  the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a      }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source code }
{  and is therefore available under the GNU General Public License, version 3 }
{  or (at your option) any later version, with the additional terms of the    }
{  Doom 3 Source Code License (Reference\doom3\COPYING.txt: preservation of    }
{  legal notices and trademarks, no use of the licensors' names for publicity,}
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.StaticFileModels;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Models.Manager.Intf, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.SurfaceCleanup.Intf, DelphiDoom.D3Render.ModelResolver.Intf;

type
  /// <summary>
  ///   The static models of the files by name (<c>models/mapobjects/chair.lwo</c>): a name with the extension
  ///   <c>ase</c>, <c>lwo</c> or <c>ma</c> (any case) gives the same <c>TD3StaticFileModel</c> every time (the key is
  ///   the name in lower case, as the canonical name of the manager), read and finished by the model manager of
  ///   <c>Framework\Formati\Models</c>; a file that cannot be read gives the default cube, as the original. Another
  ///   name gives nil (the MD5 meshes come from the modelDef of the entity). The manager (started) and the cleanup of
  ///   the surfaces (may be nil: no triangles) are injected
  /// </summary>
  TD3StaticFileModelResolver = class(TInterfacedObject, ID3RenderModelResolver)
  strict private
    FManager: IRenderModelManager;
    FCleanup: ID3SurfaceCleanup;
    FModels: TDictionary<AnsiString, ID3RenderModel>;
    FDefaultModels: Integer;
    class function IsStaticFileName(const AName: AnsiString): Boolean; static;
  public
    /// <summary>Over a started model manager with the static loaders; the cleanup may be nil</summary>
    constructor Create(const AManager: IRenderModelManager; const ACleanup: ID3SurfaceCleanup);
    destructor Destroy; override;
    /// <summary>The model of an <c>.ase</c>, <c>.lwo</c> or <c>.ma</c> name; nil for another name</summary>
    function FindModel(const AName: AnsiString): ID3RenderModel;
    /// <summary>The models made so far</summary>
    function NumModels: Integer;
    /// <summary>The models made so far that are the default cube</summary>
    function NumDefaultModels: Integer;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Render.StaticFileModel;

const
  SNilManager = 'AManager';
  SStaticExtensions: array[0..2] of string = ('ase', 'lwo', 'ma');

{ TD3StaticFileModelResolver }

constructor TD3StaticFileModelResolver.Create(const AManager: IRenderModelManager; const ACleanup: ID3SurfaceCleanup);
begin
  inherited Create;
  if not Assigned(AManager) then
    raise EArgumentNilException.Create(SNilManager);
  FManager := AManager;
  FCleanup := ACleanup;
  FModels := TDictionary<AnsiString, ID3RenderModel>.Create;
end;

destructor TD3StaticFileModelResolver.Destroy;
begin
  FModels.Free;
  inherited Destroy;
end;

class function TD3StaticFileModelResolver.IsStaticFileName(const AName: AnsiString): Boolean;
var
  LDot, LIndex: Integer;
  LExtension: string;
begin
  // idStr::ExtractFileExtension: what follows the last dot (a dot before a slash is not an extension)
  LDot := Length(AName);
  while (LDot > 0) and (AName[LDot] <> '.') and (AName[LDot] <> '/') and (AName[LDot] <> '\') do
    Dec(LDot);
  if (LDot = 0) or (AName[LDot] <> '.') then
    Exit(False);
  LExtension := string(Copy(AName, LDot + 1, MaxInt));
  for LIndex := Low(SStaticExtensions) to High(SStaticExtensions) do
    if SameText(LExtension, SStaticExtensions[LIndex]) then
      Exit(True);
  Result := False;
end;

function TD3StaticFileModelResolver.FindModel(const AName: AnsiString): ID3RenderModel;
var
  LKey: AnsiString;
  LModel: IRenderModel;
begin
  if not IsStaticFileName(AName) then
    Exit(nil);
  LKey := AnsiString(LowerCase(string(AName)));
  if FModels.TryGetValue(LKey, Result) then
    Exit;
  // idRenderModelManagerLocal::GetModel: InitFromFile, or the default model with a warning
  LModel := FManager.FindModel(AName);
  if not Assigned(LModel) then
    Exit(nil);
  if not Assigned(LModel.Static) then
    LModel.LoadModel;
  if not Assigned(LModel.Static) then
    Exit(nil);
  if LModel.IsDefaultModel then
    Inc(FDefaultModels);
  Result := TD3StaticFileModel.Create(AName, LModel.Static, LModel.IsDefaultModel, FCleanup);
  FModels.Add(LKey, Result);
end;

function TD3StaticFileModelResolver.NumModels: Integer;
begin
  Result := FModels.Count;
end;

function TD3StaticFileModelResolver.NumDefaultModels: Integer;
begin
  Result := FDefaultModels;
end;

end.

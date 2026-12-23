{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cinematics of the stages                   }
{                                                                              }
{  texture->cinematic of the stages with a videoMap or a soundMap: the         }
{  original makes it when it parses the material (idCinematic::Alloc and      }
{  InitFromFile, or idSndWindow); here when the stage is first drawn, one      }
{  object for a stage of a material, kept (slice 9 of                          }
{  docs\DOOM3_BACKEND_ARB2.md). Written for the repository.                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.StageCinematics;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.Cinematic.Intf,
  DelphiDoom.D3Backend.Cinematics.Intf;

type
  /// <summary>
  ///   Opens the cinematic of a file of a stage (idCinematic::InitFromFile with the loop of the stage); for a
  ///   soundMap AIsSoundMap is true. Never nil: a cinematic that cannot be opened gives frames without an image
  /// </summary>
  TD3CinematicOpener = reference to function(const AFileName: AnsiString; const ALoop, AIsSoundMap: Boolean):
    ID3BackendCinematic;

  /// <summary>ID3BackendCinematics: the cinematic of a stage, opened the first time and kept</summary>
  TD3StageCinematics = class(TInterfacedObject, ID3BackendCinematics)
  strict private
    FOpener: TD3CinematicOpener;
    FCinematics: TDictionary<AnsiString, ID3BackendCinematic>;
    FOpened: Integer;
  public
    /// <summary>With the opener of the files; EArgumentNilException if it is nil</summary>
    constructor Create(const AOpener: TD3CinematicOpener);
    destructor Destroy; override;
    /// <summary>
    ///   The cinematic of the stage of the material: nil for a stage without videoMap and soundMap (or out of the
    ///   stages); ED3BackendException if the opener gives nil
    /// </summary>
    function CinematicOf(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): ID3BackendCinematic;
    /// <summary>The cinematics opened so far</summary>
    property Opened: Integer read FOpened;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types;

resourcestring
  SStageCinematicsOpenerNil = 'The cinematics of the stages need an opener of the files';
  SStageCinematicsNil = 'The opener gave no cinematic for %s';

{ TD3StageCinematics }

constructor TD3StageCinematics.Create(const AOpener: TD3CinematicOpener);
begin
  inherited Create;
  if not Assigned(AOpener) then
    raise EArgumentNilException.Create(SStageCinematicsOpenerNil);
  FOpener := AOpener;
  FCinematics := TDictionary<AnsiString, ID3BackendCinematic>.Create;
end;

destructor TD3StageCinematics.Destroy;
begin
  FCinematics.Free;
  inherited Destroy;
end;

function TD3StageCinematics.CinematicOf(const AMaterial: ID3BackendMaterial;
  const AStageIndex: Integer): ID3BackendCinematic;
var
  LStage: TMaterialStage;
  LKey: AnsiString;
begin
  Result := nil;
  if not Assigned(AMaterial) or (AStageIndex < 0) or (AStageIndex >= AMaterial.NumStages) then
    Exit;
  LStage := AMaterial.Stage(AStageIndex);
  if not LStage.Texture.HasCinematic and not LStage.Texture.IsSoundMap then
    Exit;
  LKey := AMaterial.Name + AnsiString('#' + IntToStr(AStageIndex));
  if FCinematics.TryGetValue(LKey, Result) then
    Exit;
  Result := FOpener(LStage.Texture.CinematicName, LStage.Texture.CinematicLoop, LStage.Texture.IsSoundMap);
  if not Assigned(Result) then
    raise ED3BackendException.CreateFmt(SStageCinematicsNil, [string(LStage.Texture.CinematicName)]);
  FCinematics.Add(LKey, Result);
  Inc(FOpened);
end;

end.

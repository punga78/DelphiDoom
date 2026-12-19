{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the particle models found by name         }
{                                                                              }
{  The ".prt" branch of idRenderModelManagerLocal::GetModel                    }
{  (renderer\ModelManager.cpp): one idRenderModelPrt for every name, its        }
{  declaration found with declManager->FindType( DECL_PARTICLE, name ). Based  }
{  on the Doom 3 GPL Source Code (id Software). Copyright (C) 1999-2011 id      }
{  Software LLC, a ZeniMax Media company. This unit is derived from the Doom 3 }
{  GPL source code and is therefore available under the GNU General Public    }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ParticleModels;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Particle.Intf, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.ModelResolver.Intf;

type
  /// <summary>
  ///   The models of the particle systems by file name (<c>dropship1.prt</c>): a name with the extension <c>prt</c>
  ///   (any case) gives the same <c>TD3ParticleRenderModel</c> every time (the key is the name in lower case, as the
  ///   canonical name of the manager); its declaration is <c>FindType( DECL_PARTICLE, name )</c> with the default
  ///   made if it is missing (the manager drops the extension). Another name gives nil. The finder of the
  ///   declarations and the generator of the particles are injected
  /// </summary>
  TD3ParticleModelResolver = class(TInterfacedObject, ID3RenderModelResolver)
  strict private
    FFinder: IDeclFinder;
    FGenerator: IParticleGenerator;
    FModels: TDictionary<AnsiString, ID3RenderModel>;
    FSkipParticles: Boolean;
    class function IsParticleName(const AName: AnsiString): Boolean; static;
  public
    /// <summary>Over the declarations (the particle type registered) and the generator of the particles</summary>
    constructor Create(const AFinder: IDeclFinder; const AGenerator: IParticleGenerator);
    destructor Destroy; override;
    /// <summary>The model of a <c>.prt</c> name; nil for another name or a declaration that is not a particle</summary>
    function FindModel(const AName: AnsiString): ID3RenderModel;
    /// <summary>The models made so far</summary>
    function NumModels: Integer;
    /// <summary>r_skipParticles for the models made after it is set</summary>
    property SkipParticles: Boolean read FSkipParticles write FSkipParticles;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Types, DelphiDoom.D3Render.ParticleModel;

const
  SNilFinder = 'AFinder';
  SNilGenerator = 'AGenerator';
  SParticleExtension: AnsiString = 'prt';

{ TD3ParticleModelResolver }

constructor TD3ParticleModelResolver.Create(const AFinder: IDeclFinder; const AGenerator: IParticleGenerator);
begin
  inherited Create;
  if not Assigned(AFinder) then
    raise EArgumentNilException.Create(SNilFinder);
  if not Assigned(AGenerator) then
    raise EArgumentNilException.Create(SNilGenerator);
  FFinder := AFinder;
  FGenerator := AGenerator;
  FModels := TDictionary<AnsiString, ID3RenderModel>.Create;
end;

destructor TD3ParticleModelResolver.Destroy;
begin
  FModels.Free;
  inherited Destroy;
end;

class function TD3ParticleModelResolver.IsParticleName(const AName: AnsiString): Boolean;
var
  LDot: Integer;
begin
  // idStr::ExtractFileExtension: what follows the last dot (a dot before a slash is not an extension)
  LDot := Length(AName);
  while (LDot > 0) and (AName[LDot] <> '.') and (AName[LDot] <> '/') and (AName[LDot] <> '\') do
    Dec(LDot);
  Result := (LDot > 0) and (AName[LDot] = '.') and
    SameText(string(Copy(AName, LDot + 1, MaxInt)), string(SParticleExtension));
end;

function TD3ParticleModelResolver.FindModel(const AName: AnsiString): ID3RenderModel;
var
  LKey: AnsiString;
  LParticle: IDeclParticle;
  LModel: TD3ParticleRenderModel;
begin
  if not IsParticleName(AName) then
    Exit(nil);
  LKey := AnsiString(LowerCase(string(AName)));
  if FModels.TryGetValue(LKey, Result) then
    Exit;
  // idRenderModelPrt::InitFromFile
  if not Supports(FFinder.FindType(DECL_PARTICLE, AName, True), IDeclParticle, LParticle) then
    Exit(nil);
  LModel := TD3ParticleRenderModel.Create(AName, LParticle, FGenerator);
  LModel.SkipParticles := FSkipParticles;
  Result := LModel;
  FModels.Add(LKey, Result);
end;

function TD3ParticleModelResolver.NumModels: Integer;
begin
  Result := FModels.Count;
end;

end.

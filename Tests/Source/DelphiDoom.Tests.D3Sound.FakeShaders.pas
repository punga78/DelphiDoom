{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - shaders made by the tests     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.FakeShaders;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Decl.Sound.Types, DelphiDoom.Audio.SoundSample.Cache,
  DelphiDoom.D3Sound.Shader, DelphiDoom.D3Sound.ShaderSource.Intf;

type
  /// <summary>Shaders made by the test, without declarations; the source owns them</summary>
  TD3FakeShaderSource = class(TInterfacedObject, ID3SoundShaderSource)
  strict private
    FShaders: TObjectDictionary<AnsiString, TD3SoundShader>;
    FCache: TSoundSampleCache;
  public
    /// <summary>The samples come from the cache (not owned)</summary>
    constructor Create(const ACache: TSoundSampleCache);
    destructor Destroy; override;
    /// <summary>A shader of that name</summary>
    function Add(const AName: AnsiString; const AParms: TSoundShaderParms; const AEntries: TArray<AnsiString>;
      const ALeadins: TArray<AnsiString> = nil; const ASpeakerMask: Integer = 0;
      const ALeadinVolume: Single = 0): TD3SoundShader;
    /// <summary>The shader of that name, nil if none</summary>
    function FindShader(const AName: AnsiString): TD3SoundShader;
    /// <summary>Parms of a shader</summary>
    class function Parms(const AMinDistance, AMaxDistance: Single; const AFlags: Integer = 0;
      const AVolume: Single = 0): TSoundShaderParms; static;
  end;

implementation

{ TD3FakeShaderSource }

constructor TD3FakeShaderSource.Create(const ACache: TSoundSampleCache);
begin
  inherited Create;
  FCache := ACache;
  FShaders := TObjectDictionary<AnsiString, TD3SoundShader>.Create([doOwnsValues]);
end;

destructor TD3FakeShaderSource.Destroy;
begin
  FShaders.Free;
  inherited Destroy;
end;

class function TD3FakeShaderSource.Parms(const AMinDistance, AMaxDistance: Single; const AFlags: Integer;
  const AVolume: Single): TSoundShaderParms;
begin
  Result := Default(TSoundShaderParms);
  Result.MinDistance := AMinDistance;
  Result.MaxDistance := AMaxDistance;
  Result.SoundShaderFlags := AFlags;
  Result.Volume := AVolume;
end;

function TD3FakeShaderSource.Add(const AName: AnsiString; const AParms: TSoundShaderParms;
  const AEntries, ALeadins: TArray<AnsiString>; const ASpeakerMask: Integer;
  const ALeadinVolume: Single): TD3SoundShader;
begin
  Result := TD3SoundShader.Create(AName, AParms, ASpeakerMask, ALeadinVolume, ALeadins, AEntries, FCache);
  FShaders.AddOrSetValue(AName, Result);
end;

function TD3FakeShaderSource.FindShader(const AName: AnsiString): TD3SoundShader;
begin
  if not FShaders.TryGetValue(AName, Result) then
    Result := nil;
end;

end.

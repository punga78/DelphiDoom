{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - the sound shaders of the declarations      }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.DeclShaderSource;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Decl.Intf, DelphiDoom.Audio.SoundSample.Cache,
  DelphiDoom.D3Sound.Shader, DelphiDoom.D3Sound.ShaderSource.Intf;

type
  /// <summary>
  ///   <c>ID3SoundShaderSource</c> over the declaration manager: a sound declaration becomes a <c>TD3SoundShader</c>
  ///   the first time it is asked for (a missing name is the implicit shader of the sample of that name, as
  ///   <c>FindSound</c> makes it). A declaration that is not a sound shader (a placeholder type) gives nil. The
  ///   shaders are kept for the life of this object; a reload of the declarations is not seen. The cache is not owned
  /// </summary>
  TD3DeclSoundShaderSource = class(TInterfacedObject, ID3SoundShaderSource)
  strict private
    FFinder: IDeclFinder;
    FCache: TSoundSampleCache;
    FShaders: TObjectDictionary<AnsiString, TD3SoundShader>;
    function Build(const AName: AnsiString): TD3SoundShader;
  public
    /// <summary>Over the finder of the declarations and the cache of the samples</summary>
    constructor Create(const AFinder: IDeclFinder; const ACache: TSoundSampleCache);
    destructor Destroy; override;
    /// <summary>The shader of that name (any case); nil if the declaration is not a sound shader</summary>
    function FindShader(const AName: AnsiString): TD3SoundShader;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.Decl.Sound.Intf, DelphiDoom.Decl.Sound.SampleLists.Intf;

{ TD3DeclSoundShaderSource }

constructor TD3DeclSoundShaderSource.Create(const AFinder: IDeclFinder; const ACache: TSoundSampleCache);
begin
  inherited Create;
  FFinder := AFinder;
  FCache := ACache;
  FShaders := TObjectDictionary<AnsiString, TD3SoundShader>.Create([doOwnsValues]);
end;

destructor TD3DeclSoundShaderSource.Destroy;
begin
  FShaders.Free;
  inherited Destroy;
end;

function TD3DeclSoundShaderSource.Build(const AName: AnsiString): TD3SoundShader;
var
  LSound: IDeclSound;
  LLists: IDeclSoundSampleLists;
  LLeadins: TArray<AnsiString>;
  LEntries: TArray<AnsiString>;
  LIndex: Integer;
begin
  if not Supports(FFinder.FindType(DECL_SOUND, AName), IDeclSound, LSound) then
    Exit(nil);
  if Supports(LSound, IDeclSoundSampleLists, LLists) then
  begin
    SetLength(LLeadins, LLists.GetNumLeadins);
    SetLength(LEntries, LLists.GetNumEntries);
  end
  else
  begin
    // without the two counts every name is a sample
    SetLength(LLeadins, 0);
    SetLength(LEntries, LSound.GetNumSounds);
  end;
  for LIndex := 0 to High(LLeadins) do
    LLeadins[LIndex] := LSound.GetSound(LIndex);
  for LIndex := 0 to High(LEntries) do
    LEntries[LIndex] := LSound.GetSound(Length(LLeadins) + LIndex);
  Result := TD3SoundShader.Create(AName, LSound.GetParms, LSound.GetSpeakerMask, LSound.GetLeadinVolume, LLeadins,
    LEntries, FCache);
end;

function TD3DeclSoundShaderSource.FindShader(const AName: AnsiString): TD3SoundShader;
var
  LKey: AnsiString;
begin
  LKey := AnsiString(LowerCase(string(AName)));
  if FShaders.TryGetValue(LKey, Result) then
    Exit;
  Result := Build(AName);
  // a name that is not a sound shader is remembered as nil
  FShaders.Add(LKey, Result);
end;

end.

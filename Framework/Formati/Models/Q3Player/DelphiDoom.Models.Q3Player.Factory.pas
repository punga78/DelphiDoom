{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - Quake III player models, composition        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3Player.Factory;

{$I DelphiDoom.Models.inc}

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3PlayerAnimator.Intf, DelphiDoom.Models.Q3TagLerper.Intf, DelphiDoom.Models.Q3TextSource.Intf, DelphiDoom.Models.Q3AnimationParser.Intf, DelphiDoom.Models.Q3LerpFrameRunner.Intf, DelphiDoom.Models.Q3TagPositioner.Intf, DelphiDoom.Models.Q3PlayerAngles.Intf, DelphiDoom.Models.Q3AnimationLoader.Intf, DelphiDoom.Models.Q3PlayerAssembler.Intf,
  DelphiDoom.Models.Q3Player.Skin.Intf,
  DelphiDoom.Models.Q3PlayerModelLoader.Intf, DelphiDoom.Models.Q3FileProbe.Intf, DelphiDoom.Models.Q3SkinRegistry.Intf, DelphiDoom.Models.Q3SkinParser.Intf, DelphiDoom.Models.Q3ModelSource.Intf, DelphiDoom.Models.Q3PlayerFileFinder.Intf, DelphiDoom.Models.Q3SkinShaderResolver.Intf;

type
  /// <summary>The place that knows the classes of the player models (the composition root of the library)</summary>
  TQ3PlayerFactory = class
  public
    /// <summary>ALog may be nil: the warnings are then lost</summary>
    class function CreateParser(const ALog: ILog): IQ3AnimationParser; static;
    /// <summary>Builds an animation loader over ASource with a new parser that logs to ALog.</summary>
    class function CreateLoader(const ASource: IQ3TextSource; const ALog: ILog): IQ3AnimationLoader; static;
    /// <summary>Builds the runner that advances one lerp frame through the animations of AConfig.</summary>
    class function CreateLerpFrameRunner(const AConfig: IQ3AnimationConfig): IQ3LerpFrameRunner; static;
    /// <summary>Builds a legs-and-torso animator wrapping a new lerp frame runner over AConfig.</summary>
    class function CreateAnimator(const AConfig: IQ3AnimationConfig): IQ3PlayerAnimator; static;
    /// <summary>Builds the calculator of legs, torso and head axes; AConfig supplies fixedlegs and fixedtorso.</summary>
    class function CreateAngles(const AConfig: IQ3AnimationConfig): IQ3PlayerAngles; static;
    /// <summary>Builds the interpolator of MD3 tags; it keeps no state.</summary>
    class function CreateTagLerper: IQ3TagLerper; static;
    /// <summary>Builds the tag positioner with its own new tag lerper.</summary>
    class function CreateTagPositioner: IQ3TagPositioner; static;
    /// <summary>Builds the player assembler with a new tag positioner.</summary>
    class function CreateAssembler: IQ3PlayerAssembler; static;
    /// <summary>Builds the parser of .skin text; surface-limit warnings go to ALog.</summary>
    class function CreateSkinParser(const ALog: ILog): IQ3SkinParser; static;
    /// <summary>Builds a skin registry that reads .skin files from ASource and parses them with a new skin parser.</summary>
    class function CreateSkinRegistry(const ASource: IQ3TextSource; const ALog: ILog): IQ3SkinRegistry; static;
    /// <summary>Builds the finder of skin and icon files; AProbe tells which files exist.</summary>
    class function CreateFileFinder(const AProbe: IQ3FileProbe; const ALog: ILog): IQ3PlayerFileFinder; static;
    /// <summary>Builds the source of MD3 models: bytes from ASource, decoded by the static factory's MD3 reader.</summary>
    class function CreateModelSource(const ASource: IQ3TextSource; const ALog: ILog): IQ3ModelSource; static;
    /// <summary>Builds the resolver that names the shader of each surface of a model.</summary>
    class function CreateSkinShaderResolver: IQ3SkinShaderResolver; static;
    /// <summary>The loader of whole players: files from ASource, existence of files from AProbe, one skin registry</summary>
    class function CreateModelLoader(const ASource: IQ3TextSource; const AProbe: IQ3FileProbe;
      const ALog: ILog): IQ3PlayerModelLoader; static;
  end;

implementation

uses
  DelphiDoom.Models.Q3Player.AnimationParser,
  DelphiDoom.Models.Q3Player.AnimationLoader,
  DelphiDoom.Models.Q3Player.LerpFrameRunner,
  DelphiDoom.Models.Q3Player.PlayerAnimator,
  DelphiDoom.Models.Q3Player.PlayerAngles,
  DelphiDoom.Models.Q3Player.TagLerper,
  DelphiDoom.Models.Q3Player.TagPositioner,
  DelphiDoom.Models.Q3Player.PlayerAssembler,
  DelphiDoom.Models.Static.Factory,
  DelphiDoom.Models.Q3Player.Skin.Parser,
  DelphiDoom.Models.Q3Player.Skin.Registry,
  DelphiDoom.Models.Q3Player.Skin.ShaderResolver,
  DelphiDoom.Models.Q3Player.FileFinder,
  DelphiDoom.Models.Q3Player.Md3ModelSource,
  DelphiDoom.Models.Q3Player.ModelLoader;

class function TQ3PlayerFactory.CreateParser(const ALog: ILog): IQ3AnimationParser;
begin
  Result := TQ3AnimationParser.Create(ALog);
end;

class function TQ3PlayerFactory.CreateLoader(const ASource: IQ3TextSource; const ALog: ILog): IQ3AnimationLoader;
begin
  Result := TQ3AnimationLoader.Create(ASource, CreateParser(ALog));
end;

class function TQ3PlayerFactory.CreateLerpFrameRunner(const AConfig: IQ3AnimationConfig): IQ3LerpFrameRunner;
begin
  Result := TQ3LerpFrameRunner.Create(AConfig);
end;

class function TQ3PlayerFactory.CreateAnimator(const AConfig: IQ3AnimationConfig): IQ3PlayerAnimator;
begin
  Result := TQ3PlayerAnimator.Create(CreateLerpFrameRunner(AConfig));
end;

class function TQ3PlayerFactory.CreateAngles(const AConfig: IQ3AnimationConfig): IQ3PlayerAngles;
begin
  Result := TQ3PlayerAngles.Create(AConfig);
end;

class function TQ3PlayerFactory.CreateTagLerper: IQ3TagLerper;
begin
  Result := TQ3TagLerper.Create;
end;

class function TQ3PlayerFactory.CreateTagPositioner: IQ3TagPositioner;
begin
  Result := TQ3TagPositioner.Create(CreateTagLerper);
end;

class function TQ3PlayerFactory.CreateAssembler: IQ3PlayerAssembler;
begin
  Result := TQ3PlayerAssembler.Create(CreateTagPositioner);
end;

class function TQ3PlayerFactory.CreateSkinParser(const ALog: ILog): IQ3SkinParser;
begin
  Result := TQ3SkinParser.Create(ALog);
end;

class function TQ3PlayerFactory.CreateSkinRegistry(const ASource: IQ3TextSource; const ALog: ILog): IQ3SkinRegistry;
begin
  Result := TQ3SkinRegistry.Create(ASource, CreateSkinParser(ALog), ALog);
end;

class function TQ3PlayerFactory.CreateFileFinder(const AProbe: IQ3FileProbe; const ALog: ILog): IQ3PlayerFileFinder;
begin
  Result := TQ3PlayerFileFinder.Create(AProbe, ALog);
end;

class function TQ3PlayerFactory.CreateModelSource(const ASource: IQ3TextSource; const ALog: ILog): IQ3ModelSource;
begin
  Result := TQ3Md3ModelSource.Create(ASource, TStaticModelFactory.CreateMd3Reader, ALog);
end;

class function TQ3PlayerFactory.CreateSkinShaderResolver: IQ3SkinShaderResolver;
begin
  Result := TQ3SkinShaderResolver.Create;
end;

class function TQ3PlayerFactory.CreateModelLoader(const ASource: IQ3TextSource; const AProbe: IQ3FileProbe;
  const ALog: ILog): IQ3PlayerModelLoader;
begin
  Result := TQ3PlayerModelLoader.Create(CreateModelSource(ASource, ALog), CreateSkinRegistry(ASource, ALog),
    CreateFileFinder(AProbe, ALog), CreateLoader(ASource, ALog), ALog);
end;

end.

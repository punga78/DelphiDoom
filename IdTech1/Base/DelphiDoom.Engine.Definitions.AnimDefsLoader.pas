{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the animations of ANIMDEFS                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Definitions.AnimDefsLoader;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Definitions.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf,
  DelphiDoom.Engine.Shutdown.Intf,
  DelphiDoom.Engine.Definitions.Intf;

type
  /// <summary>
  ///   Reads the lump ANIMDEFS with the parser of IdTech1\Definitions and writes the animations in
  ///   the data of p_animdefs.pas (AnimDefs[], FrameDefs[] and the lists of the animated
  ///   pictures). It was P_InitFTAnims; a game without the lump keeps the animations it had
  /// </summary>
  TEngineAnimDefsLoader = class(TInterfacedObject, IEngineAnimDefsLoader)
  strict private
    FParser: IDefAnimDefsParser;
    FLumps: IEngineLumps;
    FShutdown: IEngineShutdown;
  public
    /// <summary>
    ///   The parser leaves out the animations of flats and textures that do not exist; ALumps
    ///   gives the lump ANIMDEFS; AShutdown stops the game on a lump that can not be read
    ///   (I_Error)
    /// </summary>
    constructor Create(const AParser: IDefAnimDefsParser; const ALumps: IEngineLumps;
      const AShutdown: IEngineShutdown);
    /// <summary>
    ///   Reads the lump ANIMDEFS with the parser, creates the animated flat and texture lists if missing, and refills
    ///   AnimDefs, FrameDefs and the lists of p_animdefs from it, resolving flat and texture names through r_data. A
    ///   parse error stops the game via the shutdown service; a game without the lump keeps the animations it already
    ///   had.
    /// </summary>
    procedure Load;
    /// <summary>
    ///   Frees and clears the lists of animated flats and animated textures of p_animdefs; called when the engine
    ///   shuts the animations down.
    /// </summary>
    procedure Release;
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  r_data,
  p_animdefs,
  DelphiDoom.Definitions.Types;

const
  ANIM_SCRIPT_NAME = 'ANIMDEFS';

{ TEngineAnimDefsLoader }

constructor TEngineAnimDefsLoader.Create(const AParser: IDefAnimDefsParser;
  const ALumps: IEngineLumps; const AShutdown: IEngineShutdown);
begin
  inherited Create;
  if not Assigned(AParser) then
    raise EArgumentNilException.Create('AParser');
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create('ALumps');
  if not Assigned(AShutdown) then
    raise EArgumentNilException.Create('AShutdown');
  FParser := AParser;
  FLumps := ALumps;
  FShutdown := AShutdown;
end;

procedure TEngineAnimDefsLoader.Load;
var
  LFrameIndex: Integer;
  LAnimation: PanimDef_t;
  LLump: Integer;
  LAnimations: TArray<TDefAnimation>;
  LDefinition: TDefAnimation;
  LFrame: TDefAnimFrame;
  LBase: Integer;
  LIndex: Integer;
  LInner: Integer;
begin
  // the lists exist even when the game has no ANIMDEFS (r_data reads them)
  if not Assigned(TAnimDefsRoutines.animatedflatslist) then
    TAnimDefsRoutines.animatedflatslist := TDNumberList.Create;
  if not Assigned(TAnimDefsRoutines.animatedtextureslist) then
    TAnimDefsRoutines.animatedtextureslist := TDNumberList.Create;
  LLump := FLumps.CheckNumForName(ANIM_SCRIPT_NAME);
  if LLump < 0 then
    Exit;

  TAnimDefsRoutines.animatedflatslist.Clear;
  TAnimDefsRoutines.animatedtextureslist.Clear;
  LFrameIndex := 0;
  LAnimation := @TAnimDefsRoutines.AnimDefs[0];
  TAnimDefsRoutines.AnimDefCount := 0;

  try
    LAnimations := FParser.Parse(FLumps.TextOf(LLump));
  except
    on E: EDefinitionsException do
      FShutdown.Fail(E.Message);
  end;

  for LIndex := 0 to Length(LAnimations) - 1 do
  begin
    LDefinition := LAnimations[LIndex];
    if LDefinition.Kind = TDefAnimKind.Flat then
    begin
      LAnimation._type := ANIM_FLAT;
      LBase := TRendererData.R_FlatNumForName(LDefinition.Name);
    end
    else
    begin
      LAnimation._type := ANIM_TEXTURE;
      LBase := TRendererData.R_TextureNumForName(LDefinition.Name);
    end;
    LAnimation.index := LBase;

    // The list of the animated pictures: the first one and the one of every pic line
    for LInner := 0 to Length(LDefinition.AnimatedOffsets) - 1 do
      if LAnimation._type = ANIM_FLAT then
        TAnimDefsRoutines.animatedflatslist.Add(LBase + LDefinition.AnimatedOffsets[LInner])
      else
        TAnimDefsRoutines.animatedtextureslist.Add(LBase + LDefinition.AnimatedOffsets[LInner]);

    LAnimation.startFrameDef := LFrameIndex;
    for LInner := 0 to Length(LDefinition.Frames) - 1 do
    begin
      LFrame := LDefinition.Frames[LInner];
      TAnimDefsRoutines.FrameDefs[LFrameIndex].index := LBase + LFrame.PicNumber - 1;
      TAnimDefsRoutines.FrameDefs[LFrameIndex].tics := LFrame.PackedTics;
      Inc(LFrameIndex);
    end;
    LAnimation.endFrameDef := LFrameIndex - 1;
    LAnimation.currentFrameDef := LAnimation.endFrameDef;
    LAnimation.tics := 1; // Force 1st game tic to animate
    Inc(TAnimDefsRoutines.AnimDefCount);
    Inc(LAnimation);
  end;
end;

procedure TEngineAnimDefsLoader.Release;
begin
  FreeAndNil(TAnimDefsRoutines.animatedflatslist);
  FreeAndNil(TAnimDefsRoutines.animatedtextureslist);
end;

end.

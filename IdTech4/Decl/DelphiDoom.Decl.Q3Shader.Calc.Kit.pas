{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III shader time functions - the set of calculations       }
{                                                                              }
{  The composition root of the calculations of renderer\tr_shade_calc.c of     }
{  Quake III Arena (id Software, GPL v2 or later): the tables, the noise and   }
{  the classes that read them. Based on the Quake III Arena GPL Source Code    }
{  (id Software).                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Decl.Q3Shader.Calc.Kit;

interface

uses
  DelphiDoom.Decl.Q3Shader.Calc.FuncTables, DelphiDoom.Decl.Q3Shader.Calc.Noise,
  DelphiDoom.Decl.Q3Shader.Calc.WaveEvaluator, DelphiDoom.Decl.Q3Shader.Calc.ColorCalc,
  DelphiDoom.Decl.Q3Shader.Calc.TexCoordCalc, DelphiDoom.Decl.Q3Shader.Calc.DeformCalc, DelphiDoom.Decl.Q3Shader.Calc.FogCalc,
  DelphiDoom.Decl.Q3Shader.Calc.StageColors;

type
  /// <summary>
  ///   The calculations of the shader time functions, made and wired together: it owns the function tables and
  ///   the noise (the <c>tr.sinTable</c> ... and <c>s_noise_table</c> of the original) and the classes that
  ///   use them. Two kits share nothing.
  /// </summary>
  TQ3ShaderCalc = class
  strict private
    FTables: TQ3FuncTables;
    FNoise: TQ3Noise;
    FWaves: TQ3WaveEvaluator;
    FColors: TQ3ColorCalc;
    FTexCoords: TQ3TexCoordCalc;
    FDeforms: TQ3DeformCalc;
    FFog: TQ3FogCalc;
    FStageColors: TQ3StageColors;
  public
    /// <summary>
    ///   Makes the tables, the noise and every calculation class and wires them to each other; the kit owns
    ///   them all
    /// </summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The five waveform tables (<c>tr.sinTable</c> and the others)</summary>
    property Tables: TQ3FuncTables read FTables;
    /// <summary>The noise table and noise function (<c>s_noise_table</c>, <c>R_NoiseGet4f</c>)</summary>
    property Noise: TQ3Noise read FNoise;
    /// <summary>Evaluator of a waveform at a time (WAVEVALUE, <c>EvalWaveForm</c>)</summary>
    property Waves: TQ3WaveEvaluator read FWaves;
    /// <summary>The colour generations of a stage (<c>rgbGen</c> and <c>alphaGen</c> functions)</summary>
    property Colors: TQ3ColorCalc read FColors;
    /// <summary>The texture coordinate generation and modification (<c>tcGen</c>, <c>tcMod</c>)</summary>
    property TexCoords: TQ3TexCoordCalc read FTexCoords;
    /// <summary>The vertex deformations of a shader (<c>deformVertexes</c>)</summary>
    property Deforms: TQ3DeformCalc read FDeforms;
    /// <summary>The fog of the world: density table, texture coordinates and the modulation of colors</summary>
    property Fog: TQ3FogCalc read FFog;
    /// <summary>ComputeColors: the colour and alpha generation of a stage, with the fog adjustment</summary>
    property StageColors: TQ3StageColors read FStageColors;
  end;

implementation

constructor TQ3ShaderCalc.Create;
begin
  inherited Create;
  FTables := TQ3FuncTables.Create;
  FNoise := TQ3Noise.Create;
  FWaves := TQ3WaveEvaluator.Create(FTables);
  FColors := TQ3ColorCalc.Create(FWaves, FNoise);
  FTexCoords := TQ3TexCoordCalc.Create(FWaves, FTables);
  FDeforms := TQ3DeformCalc.Create(FWaves, FTables, FNoise);
  FFog := TQ3FogCalc.Create;
  FTexCoords.Fog := FFog;
  FStageColors := TQ3StageColors.Create(FColors, FFog);
end;

destructor TQ3ShaderCalc.Destroy;
begin
  FStageColors.Free;
  FFog.Free;
  FDeforms.Free;
  FTexCoords.Free;
  FColors.Free;
  FWaves.Free;
  FNoise.Free;
  FTables.Free;
  inherited Destroy;
end;

end.

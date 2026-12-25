{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - static models: the channels of LightWave    }
{  surfaces, the envelopes and the image clips                                 }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_lwo.h     }
{  (from the LightWave 6.5 SDK). Copyright (C) 1999-2011 id Software LLC, a    }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Static.Lwo.Channel.Types;

{$I DelphiDoom.Models.inc}

interface

type
  /// <summary>A sub chunk of a LightWave chunk: its four letters, its padded size and where it starts</summary>
  TLwoSubChunk = record
    Id: Cardinal;
    Size: Integer;
    Start: Integer;
  end;

  /// <summary>A plug-in reference (lwPlugin): a shader, or a filter of a clip or of an envelope</summary>
  TLwoPlugin = record
    /// <summary>The ordinal string that sorts the shaders of a surface</summary>
    Ord: AnsiString;
    Name: AnsiString;
    Flags: Integer;
    /// <summary>The bytes of the plug-in, as they are in the file</summary>
    Data: TArray<Byte>;
  end;

  /// <summary>A key of an envelope (lwKey)</summary>
  TLwoKey = record
    Value: Single;
    Time: Single;
    /// <summary>The span shape as an LWID_ number (TCB, BEZ2, LINE...), 0 without SPAN</summary>
    Shape: Cardinal;
    Tension: Single;
    Continuity: Single;
    Bias: Single;
    Param: array[0..3] of Single;
  end;

  /// <summary>An envelope (lwEnvelope); the keys are sorted by time</summary>
  TLwoEnvelope = record
    Index: Integer;
    Kind: Integer;
    Name: AnsiString;
    Keys: TArray<TLwoKey>;
    /// <summary>Pre and post extrapolation behaviour</summary>
    Behavior: array[0..1] of Integer;
    Filters: TArray<TLwoPlugin>;
  end;

  /// <summary>A value that an envelope can animate (lwEParam)</summary>
  TLwoEParam = record
    Value: Single;
    Envelope: Integer;
  end;

  /// <summary>A vector that an envelope can animate (lwVParam)</summary>
  TLwoVParam = record
    Value: array[0..2] of Single;
    Envelope: Integer;
  end;

  /// <summary>
  ///   An image reference (lwClip). The C union of the sources is flat here: only the members of
  ///   the Kind are filled (Name: STIL, ANIM, XREF string, STCC name, ISEQ prefix)
  /// </summary>
  TLwoClip = record
    Index: Integer;
    Kind: Cardinal;
    Name: AnsiString;
    Suffix: AnsiString;
    Server: AnsiString;
    Data: TArray<Byte>;
    Digits: Integer;
    Flags: Integer;
    Offset: Integer;
    Start: Integer;
    Stop: Integer;
    CrossIndex: Integer;
    Low: Integer;
    High: Integer;
    StartTime: Single;
    Duration: Single;
    FrameRate: Single;
    Contrast: TLwoEParam;
    Brightness: TLwoEParam;
    Saturation: TLwoEParam;
    Hue: TLwoEParam;
    Gamma: TLwoEParam;
    Negative: Integer;
    ImageFilters: TArray<TLwoPlugin>;
    PixelFilters: TArray<TLwoPlugin>;
  end;

  /// <summary>The mapping from a texture to the object (lwTMap)</summary>
  TLwoTMap = record
    Size: TLwoVParam;
    Center: TLwoVParam;
    Rotate: TLwoVParam;
    Falloff: TLwoVParam;
    FallType: Integer;
    RefObject: AnsiString;
    CoordSys: Integer;
  end;

  /// <summary>The parameters of an image map texture (lwImageMap)</summary>
  TLwoImageMap = record
    Clip: Integer;
    Projection: Integer;
    VMapName: AnsiString;
    Axis: Integer;
    WrapWidthType: Integer;
    WrapHeightType: Integer;
    WrapWidth: TLwoEParam;
    WrapHeight: TLwoEParam;
    AntialiasStrength: Single;
    AntialiasFlags: Integer;
    PixelBlend: Integer;
    Stack: TLwoEParam;
    Amplitude: TLwoEParam;
  end;

  /// <summary>The parameters of a procedural texture (lwProcedural)</summary>
  TLwoProcedural = record
    Axis: Integer;
    Value: array[0..2] of Single;
    Name: AnsiString;
    Data: TArray<Byte>;
  end;

  /// <summary>A key of a gradient (lwGradKey)</summary>
  TLwoGradientKey = record
    Value: Single;
    Rgba: array[0..3] of Single;
  end;

  /// <summary>The parameters of a gradient texture (lwGradient)</summary>
  TLwoGradient = record
    ParamName: AnsiString;
    ItemName: AnsiString;
    Start: Single;
    Stop: Single;
    RepeatMode: Integer;
    Keys: TArray<TLwoGradientKey>;
    Interpolation: TArray<SmallInt>;
  end;

  /// <summary>A texture layer (lwTexture); the three parameter records replace the C union</summary>
  TLwoTexture = record
    Ord: AnsiString;
    /// <summary>IMAP, PROC or GRAD</summary>
    Kind: Cardinal;
    /// <summary>The surface channel as an LWID_ number (LWO2 only)</summary>
    Channel: Cardinal;
    Opacity: TLwoEParam;
    OpacityType: SmallInt;
    Enabled: SmallInt;
    Negative: SmallInt;
    Axis: SmallInt;
    ImageMap: TLwoImageMap;
    Procedural: TLwoProcedural;
    Gradient: TLwoGradient;
    Map: TLwoTMap;
  end;

  /// <summary>A surface value with its texture layers (lwTParam)</summary>
  TLwoTParam = record
    Value: Single;
    Envelope: Integer;
    Textures: TArray<TLwoTexture>;
  end;

  /// <summary>Reflection or transparency (lwRMap)</summary>
  TLwoRMap = record
    Value: TLwoTParam;
    Options: Integer;
    Clip: Integer;
    SeamAngle: Single;
  end;

  /// <summary>The line rendering settings (lwLine)</summary>
  TLwoLine = record
    Enabled: SmallInt;
    Flags: Word;
    Size: TLwoEParam;
  end;

  /// <summary>
  ///   What a surface (lwSurface) has beside its name, colour and smoothing angle. The engine reads
  ///   none of it
  /// </summary>
  TLwoSurfaceChannels = record
    /// <summary>The name of the surface this one was copied from (LWO2 only)</summary>
    SourceName: AnsiString;
    ColorEnvelope: Integer;
    ColorTextures: TArray<TLwoTexture>;
    Luminosity: TLwoTParam;
    Diffuse: TLwoTParam;
    Specularity: TLwoTParam;
    Glossiness: TLwoTParam;
    Reflection: TLwoRMap;
    Transparency: TLwoRMap;
    Eta: TLwoTParam;
    Translucency: TLwoTParam;
    Bump: TLwoTParam;
    SideFlags: Integer;
    Alpha: Single;
    AlphaMode: Integer;
    ColorHilite: TLwoEParam;
    ColorFilter: TLwoEParam;
    AdditiveTransparency: TLwoEParam;
    DiffuseSharpness: TLwoEParam;
    Glow: TLwoEParam;
    Line: TLwoLine;
    Shaders: TArray<TLwoPlugin>;
    /// <summary>The non zero defaults of lwDefaultSurface</summary>
    class function Default: TLwoSurfaceChannels; static;
  end;

implementation

{ TLwoSurfaceChannels }

class function TLwoSurfaceChannels.Default: TLwoSurfaceChannels;
const
  DEFAULT_GLOSSINESS: Single = 0.4;
begin
  Result := System.Default(TLwoSurfaceChannels);
  Result.Diffuse.Value := 1.0;
  Result.Glossiness.Value := DEFAULT_GLOSSINESS;
  Result.Bump.Value := 1.0;
  Result.Eta.Value := 1.0;
  Result.SideFlags := 1;
end;

end.

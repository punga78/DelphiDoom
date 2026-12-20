{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the cases of the      }
{  stencil shadows and their replay                                            }
{                                                                              }
{  The lines of the cases that Tools\Verifica\254\shadowgen.c reads ("tess"    }
{  with tess and the light direction, "finish" with r_shadows and the stencil  }
{  bits) and the replay of a file of cases through TQ3StencilShadows, folded   }
{  as shadowgen.c folds its output: every run of triangle strips becomes        }
{  "strips <count> h:<FNV-1a 64>". Used by Tests.Q3Render.Shadows (the         }
{  goldens of the C) and by Tests.Quake3.NetShadow (the batches of a game)      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.ShadowCases;
{$I DelphiDoom.Q3Render.inc}

// the hash wraps around on purpose
{$Q-}
{$R-}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Collision.Q3.Types, DelphiDoom.Decl.Q3Shader.Calc.Types;

type
  /// <summary>The lines of the cases of shadowgen.c and their replay</summary>
  TQ3ShadowCases = class sealed
  strict private
    class function Bits(const AValue: Single): string; static;
    class function FromHex(const AText: string): Single; static;
    class procedure Fold(ALines, AOutput: TStrings); static;
  public
    /// <summary>A "tess" line: the first NumVertexes vertexes and NumIndexes indexes of ATess</summary>
    class function TessCase(const ALabel: string; AStencilBits: Integer; AIsMirror: Boolean;
      const ATess: TQ3ShaderTess; const ALightDirection: TQ3Vec3): string; static;
    /// <summary>A "finish" line</summary>
    class function FinishCase(const ALabel: string; AShadows, AStencilBits: Integer): string; static;
    /// <summary>
    ///   Runs the cases in order through one TQ3StencilShadows (its tables keep what a case left, as the statics of
    ///   the C) and writes what shadowgen.c writes for them
    /// </summary>
    class procedure Run(ACases, AOutput: TStrings); static;
    /// <summary>A tess with room for SHADER_MAX_VERTEXES vertexes and SHADER_MAX_INDEXES indexes, empty</summary>
    class function EmptyTess: TQ3ShaderTess; static;
  end;

implementation

uses
  DelphiDoom.OpenGl.Recorder.Intf, DelphiDoom.Q3Render.Backend.Gl, DelphiDoom.Q3Render.Backend.Shadows;

const
  SHADER_MAX_VERTEXES = 1000;
  SHADER_MAX_INDEXES = 6 * SHADER_MAX_VERTEXES;
  STRIP_BEGIN = 'glBegin($0005)';
  STRIP_END = 'glEnd()';
  FNV_OFFSET: UInt64 = $CBF29CE484222325;
  FNV_PRIME: UInt64 = $100000001B3;

resourcestring
  SUnknownCase = 'unknown case: %s';

type
  /// <summary>A recorder that keeps every line, in a frame or not</summary>
  TLineRecorder = class(TInterfacedObject, IGlCallRecorder)
  strict private
    FLines: TStrings;
  public
    constructor Create(ALines: TStrings);
    procedure BeginFrame;
    procedure EndFrame(const ALabel: string);
    procedure DiscardFrame;
    procedure Call(const ALine: string);
    function Stream: TStream;
    function FrameCount: Integer;
    function InFrame: Boolean;
  end;

constructor TLineRecorder.Create(ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

procedure TLineRecorder.BeginFrame;
begin
end;

procedure TLineRecorder.EndFrame(const ALabel: string);
begin
end;

procedure TLineRecorder.DiscardFrame;
begin
end;

procedure TLineRecorder.Call(const ALine: string);
begin
  FLines.Add(ALine);
end;

function TLineRecorder.Stream: TStream;
begin
  Result := nil;
end;

function TLineRecorder.FrameCount: Integer;
begin
  Result := 0;
end;

function TLineRecorder.InFrame: Boolean;
begin
  Result := True;
end;

class function TQ3ShadowCases.Bits(const AValue: Single): string;
var
  LCopy: Single;
begin
  LCopy := AValue;
  Result := LowerCase(IntToHex(PCardinal(@LCopy)^, 8));
end;

class function TQ3ShadowCases.FromHex(const AText: string): Single;
var
  LBits: Cardinal;
begin
  LBits := Cardinal(StrToInt64('$' + AText));
  Result := PSingle(@LBits)^;
end;

class function TQ3ShadowCases.EmptyTess: TQ3ShaderTess;
begin
  Result := Default(TQ3ShaderTess);
  SetLength(Result.Xyz, SHADER_MAX_VERTEXES * 4);
  SetLength(Result.Normal, SHADER_MAX_VERTEXES * 4);
  SetLength(Result.TexCoords, SHADER_MAX_VERTEXES * 4);
  SetLength(Result.VertexColors, SHADER_MAX_VERTEXES * 4);
  SetLength(Result.Indexes, SHADER_MAX_INDEXES);
end;

class function TQ3ShadowCases.TessCase(const ALabel: string; AStencilBits: Integer; AIsMirror: Boolean;
  const ATess: TQ3ShaderTess; const ALightDirection: TQ3Vec3): string;
var
  LBuilder: TStringBuilder;
  LIndex, LAxis: Integer;
begin
  LBuilder := TStringBuilder.Create;
  try
    LBuilder.Append('tess ').Append(ALabel).Append(' ').Append(AStencilBits).Append(' ').Append(Ord(AIsMirror));
    LBuilder.Append(' ').Append(ATess.NumVertexes).Append(' ').Append(ATess.NumIndexes);
    for LAxis := 0 to 2 do
      LBuilder.Append(' ').Append(Bits(ALightDirection[LAxis]));
    for LIndex := 0 to ATess.NumVertexes - 1 do
      for LAxis := 0 to 2 do
        LBuilder.Append(' ').Append(Bits(ATess.Xyz[LIndex * 4 + LAxis]));
    for LIndex := 0 to ATess.NumIndexes - 1 do
      LBuilder.Append(' ').Append(ATess.Indexes[LIndex]);
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

class function TQ3ShadowCases.FinishCase(const ALabel: string; AShadows, AStencilBits: Integer): string;
begin
  Result := Format('finish %s %d %d', [ALabel, AShadows, AStencilBits]);
end;

class procedure TQ3ShadowCases.Fold(ALines, AOutput: TStrings);
var
  LIndex, LCount: Integer;
  LHash: UInt64;
  LBytes: TBytes;
  LByte: Byte;
  LDone: Boolean;
begin
  LIndex := 0;
  while LIndex < ALines.Count do
  begin
    if ALines[LIndex] = STRIP_BEGIN then
    begin
      LCount := 0;
      LHash := FNV_OFFSET;
      while (LIndex < ALines.Count) and (ALines[LIndex] = STRIP_BEGIN) do
      begin
        // one strip: glBegin, four vertexes, glEnd; each line with its \n
        repeat
          LBytes := TEncoding.ANSI.GetBytes(ALines[LIndex] + #10);
          for LByte in LBytes do
          begin
            LHash := LHash xor LByte;
            LHash := LHash * FNV_PRIME;
          end;
          LDone := ALines[LIndex] = STRIP_END;
          Inc(LIndex);
        until LDone or (LIndex >= ALines.Count);
        Inc(LCount);
      end;
      AOutput.Add(Format('strips %d h:%s', [LCount, LowerCase(IntToHex(LHash, 16))]));
    end
    else
    begin
      AOutput.Add(ALines[LIndex]);
      Inc(LIndex);
    end;
  end;
end;

class procedure TQ3ShadowCases.Run(ACases, AOutput: TStrings);
var
  LLines: TStringList;
  LSink: IQ3GlSink;
  LShadows: TQ3StencilShadows;
  LTess: TQ3ShaderTess;
  LWords: TArray<string>;
  LLine: string;
  LPosition, LIndex, LAxis, LStencilBits: Integer;
  LMirror: Boolean;
  LLight: TQ3Vec3;
begin
  LLines := TStringList.Create;
  try
    LSink := TQ3GlRecordingSink.Create(TLineRecorder.Create(LLines));
    LShadows := TQ3StencilShadows.Create(LSink,
      procedure
      begin
        LLines.Add('GL_Bind(white)');
      end,
      procedure(AState: Cardinal)
      begin
        LLines.Add('GL_State(' + UIntToStr(AState) + ')');
      end);
    try
      LTess := EmptyTess;
      for LLine in ACases do
      begin
        LWords := LLine.Trim.Split([' '], TStringSplitOptions.ExcludeEmpty);
        if Length(LWords) = 0 then
          Continue;
        AOutput.Add('case ' + LWords[1]);
        LLines.Clear;
        if LWords[0] = 'tess' then
        begin
          LStencilBits := StrToInt(LWords[2]);
          LMirror := StrToInt(LWords[3]) <> 0;
          LTess.NumVertexes := StrToInt(LWords[4]);
          LTess.NumIndexes := StrToInt(LWords[5]);
          for LAxis := 0 to 2 do
            LLight[LAxis] := FromHex(LWords[6 + LAxis]);
          LPosition := 9;
          for LIndex := 0 to LTess.NumVertexes - 1 do
            for LAxis := 0 to 2 do
            begin
              LTess.Xyz[LIndex * 4 + LAxis] := FromHex(LWords[LPosition]);
              Inc(LPosition);
            end;
          for LIndex := 0 to LTess.NumIndexes - 1 do
          begin
            LTess.Indexes[LIndex] := StrToInt(LWords[LPosition]);
            Inc(LPosition);
          end;
          LShadows.TessEnd(LTess, LLight, LMirror, LStencilBits);
        end
        else if LWords[0] = 'finish' then
          LShadows.Finish(StrToInt(LWords[2]), StrToInt(LWords[3]))
        else
          raise EArgumentException.CreateFmt(SUnknownCase, [LWords[0]]);
        Fold(LLines, AOutput);
      end;
    finally
      LShadows.Free;
    end;
  finally
    LLines.Free;
  end;
end;

end.

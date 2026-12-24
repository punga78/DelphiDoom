{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the calls of the backend on a GL           }
{                                                                              }
{  The sink of a real context: each call of the backend (a name and its        }
{  arguments, see Backend.Gl) becomes a typed call of IQ3GlApi. The pointer    }
{  calls of the backend are symbolic (a number says which buffer): what the    }
{  card reads arrives with glDrawElements, as blocks packed with no gap, and   }
{  the real pointers are set there.                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Backend.Gl.DispatchSink;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Q3Render.Backend.Gl,
  DelphiDoom.Q3Render.Backend.Gl.Api;

type
  /// <summary>
  ///   IQ3GlSink over IQ3GlApi. A name that is not known, or arguments that are not the ones of the name, raise
  ///   EQ3RenderException: a change of the backend must not draw wrong in silence. glLockArraysEXT and
  ///   glUnlockArraysEXT are dropped (the C locks after the pointers are set, here they are set only at the draw;
  ///   the compiled vertex arrays only make the draw faster). The sink assumes the state GL_SetDefaultState leaves
  ///   (TQ3GlDefaultState): unit 0, the colour and texture coordinate arrays off
  /// </summary>
  TQ3GlDispatchSink = class(TInterfacedObject, IQ3GlSink)
  strict private
    type
      TArguments = TArray<TQ3GlArg>;
      TCommandHandler = reference to procedure(const AArguments: TArguments);
      TCommand = record
        // one letter for each argument: i integer, e enum, f single, d double, b block
        Signature: string;
        Handler: TCommandHandler;
      end;
    var
      FApi: IQ3GlApi;
      FCommands: TDictionary<string, TCommand>;
      FClientUnit: Integer;
      FColorArray: Boolean;
      FTexCoordArray: array[0..1] of Boolean;
    procedure Add(const AName, ASignature: string; const AHandler: TCommandHandler);
    procedure Ignore(const AName, ASignature: string);
    procedure RegisterStateCommands;
    procedure RegisterGeometryCommands;
    procedure SetClientState(AEnabled: Boolean; ACapability: Cardinal);
    procedure Draw(const AArguments: TArguments);
    class function Matches(const ASignature: string; const AArguments: array of TQ3GlArg): Boolean; static;
    class function DataOf(const ABlock: TBytes): Pointer; static;
  public
    /// <summary>The GL the calls go to</summary>
    constructor Create(const AApi: IQ3GlApi);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure Call(const AName: string; const AArguments: array of TQ3GlArg);
    /// <inheritdoc/>
    function ReadDepth(AX, AY: Integer): Single;
  end;

implementation

uses
  DelphiDoom.Q3Render.Types;

resourcestring
  SUnknownCall = 'The GL call %s of the backend is not known';
  SWrongArguments = 'The GL call %s does not take these arguments';
  SBadMatrix = 'A matrix of %d bytes instead of 64';
  SBadPlane = 'A clip plane of %d bytes instead of 32';
  SNoVertexes = 'glDrawElements of %d indexes without vertexes';

const
  MATRIX_BYTES = 16 * SizeOf(Single);
  PLANE_BYTES = 4 * SizeOf(Double);

constructor TQ3GlDispatchSink.Create(const AApi: IQ3GlApi);
begin
  inherited Create;
  if not Assigned(AApi) then
    raise EArgumentNilException.Create('AApi');
  FApi := AApi;
  FCommands := TDictionary<string, TCommand>.Create;
  RegisterStateCommands;
  RegisterGeometryCommands;
end;

destructor TQ3GlDispatchSink.Destroy;
begin
  FCommands.Free;
  inherited Destroy;
end;

procedure TQ3GlDispatchSink.Add(const AName, ASignature: string; const AHandler: TCommandHandler);
var
  LCommand: TCommand;
begin
  LCommand.Signature := ASignature;
  LCommand.Handler := AHandler;
  FCommands.Add(AName, LCommand);
end;

procedure TQ3GlDispatchSink.Ignore(const AName, ASignature: string);
begin
  Add(AName, ASignature,
    procedure(const AArguments: TArguments)
    begin
    end);
end;

procedure TQ3GlDispatchSink.RegisterStateCommands;
begin
  Add('glActiveTextureARB', 'e',
    procedure(const AArguments: TArguments)
    begin
      FApi.ActiveTexture(Cardinal(AArguments[0].IntValue));
    end);
  Add('glClientActiveTextureARB', 'e',
    procedure(const AArguments: TArguments)
    begin
      FClientUnit := Ord(AArguments[0].IntValue = GL_TEXTURE1_ARB);
      FApi.ClientActiveTexture(Cardinal(AArguments[0].IntValue));
    end);
  Add('glAlphaFunc', 'ef',
    procedure(const AArguments: TArguments)
    begin
      FApi.AlphaFunc(Cardinal(AArguments[0].IntValue), AArguments[1].FloatValue);
    end);
  Add('glBindTexture', 'ei',
    procedure(const AArguments: TArguments)
    begin
      FApi.BindTexture(Cardinal(AArguments[0].IntValue), Integer(AArguments[1].IntValue));
    end);
  Add('glBlendFunc', 'ee',
    procedure(const AArguments: TArguments)
    begin
      FApi.BlendFunc(Cardinal(AArguments[0].IntValue), Cardinal(AArguments[1].IntValue));
    end);
  Add('glClear', 'i',
    procedure(const AArguments: TArguments)
    begin
      FApi.Clear(Cardinal(AArguments[0].IntValue));
    end);
  Add('glCullFace', 'e',
    procedure(const AArguments: TArguments)
    begin
      FApi.CullFace(Cardinal(AArguments[0].IntValue));
    end);
  Add('glDepthFunc', 'e',
    procedure(const AArguments: TArguments)
    begin
      FApi.DepthFunc(Cardinal(AArguments[0].IntValue));
    end);
  Add('glDepthMask', 'i',
    procedure(const AArguments: TArguments)
    begin
      FApi.DepthMask(AArguments[0].IntValue <> 0);
    end);
  Add('glDepthRange', 'dd',
    procedure(const AArguments: TArguments)
    begin
      FApi.DepthRange(AArguments[0].FloatValue, AArguments[1].FloatValue);
    end);
  Add('glEnable', 'e',
    procedure(const AArguments: TArguments)
    begin
      FApi.Enable(Cardinal(AArguments[0].IntValue));
    end);
  Add('glDisable', 'e',
    procedure(const AArguments: TArguments)
    begin
      FApi.Disable(Cardinal(AArguments[0].IntValue));
    end);
  Add('glEnableClientState', 'e',
    procedure(const AArguments: TArguments)
    begin
      SetClientState(True, Cardinal(AArguments[0].IntValue));
    end);
  Add('glDisableClientState', 'e',
    procedure(const AArguments: TArguments)
    begin
      SetClientState(False, Cardinal(AArguments[0].IntValue));
    end);
  Add('glDrawBuffer', 'e',
    procedure(const AArguments: TArguments)
    begin
      FApi.DrawBuffer(Cardinal(AArguments[0].IntValue));
    end);
  Add('glFinish', '',
    procedure(const AArguments: TArguments)
    begin
      FApi.Finish;
    end);
  Add('glPolygonMode', 'ee',
    procedure(const AArguments: TArguments)
    begin
      FApi.PolygonMode(Cardinal(AArguments[0].IntValue), Cardinal(AArguments[1].IntValue));
    end);
  Add('glPolygonOffset', 'ff',
    procedure(const AArguments: TArguments)
    begin
      FApi.PolygonOffset(AArguments[0].FloatValue, AArguments[1].FloatValue);
    end);
  Add('glScissor', 'iiii',
    procedure(const AArguments: TArguments)
    begin
      FApi.Scissor(Integer(AArguments[0].IntValue), Integer(AArguments[1].IntValue),
        Integer(AArguments[2].IntValue), Integer(AArguments[3].IntValue));
    end);
  Add('glViewport', 'iiii',
    procedure(const AArguments: TArguments)
    begin
      FApi.Viewport(Integer(AArguments[0].IntValue), Integer(AArguments[1].IntValue),
        Integer(AArguments[2].IntValue), Integer(AArguments[3].IntValue));
    end);
  Add('glTexEnvf', 'eef',
    procedure(const AArguments: TArguments)
    begin
      FApi.TexEnv(Cardinal(AArguments[0].IntValue), Cardinal(AArguments[1].IntValue), AArguments[2].FloatValue);
    end);
  // the stencil shadows (tr_shadows.c)
  Add('glColorMask', 'iiii',
    procedure(const AArguments: TArguments)
    begin
      FApi.ColorMask(AArguments[0].IntValue <> 0, AArguments[1].IntValue <> 0, AArguments[2].IntValue <> 0,
        AArguments[3].IntValue <> 0);
    end);
  Add('glStencilFunc', 'eii',
    procedure(const AArguments: TArguments)
    begin
      FApi.StencilFunc(Cardinal(AArguments[0].IntValue), Integer(AArguments[1].IntValue),
        Cardinal(AArguments[2].IntValue));
    end);
  Add('glStencilOp', 'eee',
    procedure(const AArguments: TArguments)
    begin
      FApi.StencilOp(Cardinal(AArguments[0].IntValue), Cardinal(AArguments[1].IntValue),
        Cardinal(AArguments[2].IntValue));
    end);
end;

procedure TQ3GlDispatchSink.RegisterGeometryCommands;
begin
  Add('glMatrixMode', 'e',
    procedure(const AArguments: TArguments)
    begin
      FApi.MatrixMode(Cardinal(AArguments[0].IntValue));
    end);
  Add('glLoadIdentity', '',
    procedure(const AArguments: TArguments)
    begin
      FApi.LoadIdentity;
    end);
  Add('glLoadMatrixf', 'b',
    procedure(const AArguments: TArguments)
    begin
      if Length(AArguments[0].Block) <> MATRIX_BYTES then
        raise EQ3RenderException.CreateFmt(SBadMatrix, [Length(AArguments[0].Block)]);
      FApi.LoadMatrix(DataOf(AArguments[0].Block));
    end);
  Add('glClipPlane', 'eb',
    procedure(const AArguments: TArguments)
    begin
      if Length(AArguments[1].Block) <> PLANE_BYTES then
        raise EQ3RenderException.CreateFmt(SBadPlane, [Length(AArguments[1].Block)]);
      FApi.ClipPlane(Cardinal(AArguments[0].IntValue), DataOf(AArguments[1].Block));
    end);
  Add('glOrtho', 'dddddd',
    procedure(const AArguments: TArguments)
    begin
      FApi.Ortho(AArguments[0].FloatValue, AArguments[1].FloatValue, AArguments[2].FloatValue,
        AArguments[3].FloatValue, AArguments[4].FloatValue, AArguments[5].FloatValue);
    end);
  Add('glPushMatrix', '',
    procedure(const AArguments: TArguments)
    begin
      FApi.PushMatrix;
    end);
  Add('glPopMatrix', '',
    procedure(const AArguments: TArguments)
    begin
      FApi.PopMatrix;
    end);
  Add('glTranslatef', 'fff',
    procedure(const AArguments: TArguments)
    begin
      FApi.Translate(AArguments[0].FloatValue, AArguments[1].FloatValue, AArguments[2].FloatValue);
    end);
  Add('glBegin', 'e',
    procedure(const AArguments: TArguments)
    begin
      FApi.BeginPrimitive(Cardinal(AArguments[0].IntValue));
    end);
  Add('glEnd', '',
    procedure(const AArguments: TArguments)
    begin
      FApi.EndPrimitive;
    end);
  Add('glColor3f', 'fff',
    procedure(const AArguments: TArguments)
    begin
      FApi.Color3(AArguments[0].FloatValue, AArguments[1].FloatValue, AArguments[2].FloatValue);
    end);
  Add('glColor4f', 'ffff',
    procedure(const AArguments: TArguments)
    begin
      FApi.Color4(AArguments[0].FloatValue, AArguments[1].FloatValue, AArguments[2].FloatValue,
        AArguments[3].FloatValue);
    end);
  Add('glLineWidth', 'f',
    procedure(const AArguments: TArguments)
    begin
      FApi.LineWidth(AArguments[0].FloatValue);
    end);
  Add('glTexCoord2fv', 'ff',
    procedure(const AArguments: TArguments)
    begin
      FApi.TexCoord2(AArguments[0].FloatValue, AArguments[1].FloatValue);
    end);
  Add('glVertex3f', 'fff',
    procedure(const AArguments: TArguments)
    begin
      FApi.Vertex3(AArguments[0].FloatValue, AArguments[1].FloatValue, AArguments[2].FloatValue);
    end);
  Add('glVertex3fv', 'fff',
    procedure(const AArguments: TArguments)
    begin
      FApi.Vertex3(AArguments[0].FloatValue, AArguments[1].FloatValue, AArguments[2].FloatValue);
    end);
  Add('glDrawElements', 'eiebbbbb',
    procedure(const AArguments: TArguments)
    begin
      Draw(AArguments);
    end);
  // size, type, stride and the number of the buffer: the data comes with glDrawElements
  Ignore('glVertexPointer', 'ieii');
  Ignore('glColorPointer', 'ieii');
  Ignore('glTexCoordPointer', 'ieii');
  Ignore('glLockArraysEXT', 'ii');
  Ignore('glUnlockArraysEXT', '');
end;

class function TQ3GlDispatchSink.Matches(const ASignature: string; const AArguments: array of TQ3GlArg): Boolean;
const
  LETTERS: array[TQ3GlArgKind] of Char = ('i', 'e', 'f', 'd', 'b');
var
  LIndex: Integer;
begin
  if Length(ASignature) <> Length(AArguments) then
    Exit(False);
  for LIndex := 0 to High(AArguments) do
    if ASignature.Chars[LIndex] <> LETTERS[AArguments[LIndex].Kind] then
      Exit(False);
  Result := True;
end;

procedure TQ3GlDispatchSink.Call(const AName: string; const AArguments: array of TQ3GlArg);
var
  LCommand: TCommand;
  LArguments: TArguments;
  LIndex: Integer;
begin
  if not FCommands.TryGetValue(AName, LCommand) then
    raise EQ3RenderException.CreateFmt(SUnknownCall, [AName]);
  if not Matches(LCommand.Signature, AArguments) then
    raise EQ3RenderException.CreateFmt(SWrongArguments, [AName]);
  SetLength(LArguments, Length(AArguments));
  for LIndex := 0 to High(AArguments) do
    LArguments[LIndex] := AArguments[LIndex];
  LCommand.Handler(LArguments);
end;

function TQ3GlDispatchSink.ReadDepth(AX, AY: Integer): Single;
begin
  Result := FApi.ReadDepth(AX, AY);
end;

class function TQ3GlDispatchSink.DataOf(const ABlock: TBytes): Pointer;
begin
  if Length(ABlock) = 0 then
    Result := nil
  else
    Result := @ABlock[0];
end;

procedure TQ3GlDispatchSink.SetClientState(AEnabled: Boolean; ACapability: Cardinal);
begin
  case ACapability of
    GL_COLOR_ARRAY:
      FColorArray := AEnabled;
    GL_TEXTURE_COORD_ARRAY:
      FTexCoordArray[FClientUnit] := AEnabled;
  end;
  if AEnabled then
    FApi.EnableClientState(ACapability)
  else
    FApi.DisableClientState(ACapability);
end;

procedure TQ3GlDispatchSink.Draw(const AArguments: TArguments);
const
  TEXTURE_UNITS: array[0..1] of Cardinal = (GL_TEXTURE0_ARB, GL_TEXTURE1_ARB);
var
  LCount, LUnit, LApiUnit: Integer;
  LOff: array[0..1] of Boolean;
  LColorOff: Boolean;

  procedure SelectUnit(AUnit: Integer);
  begin
    if AUnit = LApiUnit then
      Exit;
    FApi.ClientActiveTexture(TEXTURE_UNITS[AUnit]);
    LApiUnit := AUnit;
  end;

begin
  // mode, count, type, indexes, positions (3 floats), the two sets of texture coordinates (2 floats), colours (4 bytes)
  LCount := Integer(AArguments[1].IntValue);
  if LCount <= 0 then
    Exit;
  if Length(AArguments[4].Block) = 0 then
    raise EQ3RenderException.CreateFmt(SNoVertexes, [LCount]);
  FApi.VertexPointer(3, GL_FLOAT, 0, DataOf(AArguments[4].Block));
  LApiUnit := FClientUnit;
  for LUnit := 0 to 1 do
  begin
    // an array that is on and has no data would be read through the pointer of an earlier draw: off for this one
    LOff[LUnit] := (Length(AArguments[5 + LUnit].Block) = 0) and FTexCoordArray[LUnit];
    if Length(AArguments[5 + LUnit].Block) > 0 then
    begin
      SelectUnit(LUnit);
      FApi.TexCoordPointer(2, GL_FLOAT, 0, DataOf(AArguments[5 + LUnit].Block));
    end
    else if LOff[LUnit] then
    begin
      SelectUnit(LUnit);
      FApi.DisableClientState(GL_TEXTURE_COORD_ARRAY);
    end;
  end;
  LColorOff := (Length(AArguments[7].Block) = 0) and FColorArray;
  if Length(AArguments[7].Block) > 0 then
    FApi.ColorPointer(4, GL_UNSIGNED_BYTE, 0, DataOf(AArguments[7].Block))
  else if LColorOff then
    FApi.DisableClientState(GL_COLOR_ARRAY);

  FApi.DrawElements(Cardinal(AArguments[0].IntValue), LCount, Cardinal(AArguments[2].IntValue),
    DataOf(AArguments[3].Block));

  if LColorOff then
    FApi.EnableClientState(GL_COLOR_ARRAY);
  for LUnit := 0 to 1 do
    if LOff[LUnit] then
    begin
      SelectUnit(LUnit);
      FApi.EnableClientState(GL_TEXTURE_COORD_ARRAY);
    end;
  SelectUnit(FClientUnit);
end;

end.

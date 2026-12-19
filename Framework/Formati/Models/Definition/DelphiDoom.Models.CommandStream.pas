{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - the commands of a procedural model          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.CommandStream;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Models.Types,
  DelphiDoom.Models.Intf,
  DelphiDoom.Models.ModelCommandStream.Intf;

type
  /// <summary>
  ///   The list of commands of a procedural model (the old TDDModelLoader, without the script
  ///   and the OpenGL calls). The memory is a dynamic array of 24 byte records: the binary
  ///   model (DMX) is that array with a header of two integers.
  /// </summary>
  TModelCommandStream = class(TInterfacedObject, IModelCommandStream)
  strict private
    FCommands: TArray<TModelCommand>;
    FCommandCount: Integer;
    FCurrentFrame: Integer;
    FMaxRecursionDepth: Integer;
    FRecursionDepth: Integer;
    FRecursionFrames: TList<Integer>;
    FFrames: TArray<Integer>;
    procedure PlayFrame(const AFrame: Integer; const ARenderer: IModelRenderer);
  public
    /// <summary>
    /// Makes an empty command list. The recursion limit starts at MODEL_DEFAULT_RECURSION_DEPTH.
    /// </summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Number of commands stored, not the capacity of the internal array.</summary>
    function GetCommandCount: Integer;
    /// <summary>Returns a copy of one command record, in the order it was added.</summary>
    /// <param name="AIndex">Zero based position, 0 to CommandCount - 1.</param>
    /// <remarks>Raises EModelsException (SModelsInvalidCommand) when the index is out of range.</remarks>
    function GetCommand(const AIndex: Integer): TModelCommand;
    /// <summary>The frame number that the next AddCommand call will stamp on its command.</summary>
    function GetCurrentFrame: Integer;
    /// <summary>
    /// Chooses the frame of the commands added from now on. Any integer is accepted and commands
    /// already stored keep their own frame.
    /// </summary>
    procedure SetCurrentFrame(const AValue: Integer);
    /// <summary>The deepest nesting of CALLFRAME commands that Play will follow.</summary>
    function GetMaxRecursionDepth: Integer;
    /// <summary>
    /// Sets the nesting limit used by Play. A value of 0 or less makes Play draw nothing; the value
    /// is not reset by Clear.
    /// </summary>
    procedure SetMaxRecursionDepth(const AValue: Integer);
    /// <summary>
    /// Number of distinct frames found by the last IdentifyFrames (or LoadFromBytes). It is 0 until
    /// one of them runs and again after Clear.
    /// </summary>
    function GetFrameCount: Integer;
    /// <summary>Frame number stored at a position of the sorted frame list.</summary>
    /// <param name="AIndex">Position in the list, 0 to FrameCount - 1.</param>
    /// <remarks>Raises EModelsException (SModelsInvalidFramePosition) when out of range.</remarks>
    function GetFrame(const AIndex: Integer): Integer;
    /// <summary>
    /// Drops all commands and the frame list, sets the current frame to 0 and the running recursion
    /// depth to 0. MaxRecursionDepth is kept.
    /// </summary>
    procedure Clear;
    /// <summary>
    /// Appends one command stamped with the current frame; the array grows 16 records at a time.
    /// The command number is not validated here: an unknown one is silently skipped by Play.
    /// </summary>
    /// <param name="ACommand">One of the MODEL_CMD_* numbers.</param>
    /// <param name="AParam0">First parameter (mode, texture u, x, red, angle or frame).</param>
    /// <param name="AParam1">Second parameter; 0 when the command does not use it.</param>
    /// <param name="AParam2">Third parameter; 0 when the command does not use it.</param>
    /// <param name="AParam3">Fourth parameter (alpha or rotation axis z); 0 when unused.</param>
    procedure AddCommand(const ACommand: Integer; const AParam0: Single = 0.0;
      const AParam1: Single = 0.0; const AParam2: Single = 0.0; const AParam3: Single = 0.0);
    /// <summary>
    /// Rebuilds the sorted list of frames without duplicates: the frame of every command, plus the
    /// target of every CALLFRAME command (its first parameter rounded to an integer).
    /// </summary>
    procedure IdentifyFrames;
    /// <summary>
    /// Binary search in the frame list built by IdentifyFrames; returns the position of the frame
    /// or -1 when it is absent (also when IdentifyFrames has not run yet).
    /// </summary>
    /// <param name="AFrame">Frame number to look for.</param>
    function IndexOfFrame(const AFrame: Integer): Integer;
    /// <summary>
    /// Reads a DMX file: two integers (magic DMX_MAGIC, command count) followed by the 24 byte
    /// command records, copied raw in the byte order of the machine (little endian on x86). The
    /// existing commands are replaced and the frame list is rebuilt.
    /// </summary>
    /// <param name="ABytes">Whole content of the file.</param>
    /// <returns>False when the magic differs or the count is negative (nothing changes).</returns>
    /// <remarks>
    /// Raises EModelsException when there are fewer than 8 bytes or fewer bytes than the count says.
    /// </remarks>
    function LoadFromBytes(const ABytes: TBytes): Boolean;
    /// <summary>
    /// Writes the DMX image: magic, count and the raw command records. LoadFromBytes reads it back.
    /// </summary>
    function SaveToBytes: TBytes;
    /// <summary>
    /// Sends the commands whose frame equals AFrame to the renderer, in insertion order. CALLFRAME
    /// plays another frame in line. A frame already being played, or one beyond
    /// MaxRecursionDepth, is skipped silently. Unknown command numbers are ignored.
    /// </summary>
    /// <param name="AFrame">Frame number to draw (not a position in the frame list).</param>
    /// <param name="ARenderer">Receives one call per command; it must not be nil.</param>
    procedure Play(const AFrame: Integer; const ARenderer: IModelRenderer);
  end;

implementation

uses
  System.Math;

{ TModelCommandStream }

constructor TModelCommandStream.Create;
begin
  inherited Create;
  FMaxRecursionDepth := MODEL_DEFAULT_RECURSION_DEPTH;
  FRecursionFrames := TList<Integer>.Create;
end;

destructor TModelCommandStream.Destroy;
begin
  FRecursionFrames.Free;
  inherited Destroy;
end;

function TModelCommandStream.GetCommandCount: Integer;
begin
  Result := FCommandCount;
end;

function TModelCommandStream.GetCommand(const AIndex: Integer): TModelCommand;
begin
  if (AIndex < 0) or (AIndex >= FCommandCount) then
    raise EModelsException.CreateFmt(SModelsInvalidCommand, [AIndex]);
  Result := FCommands[AIndex];
end;

function TModelCommandStream.GetCurrentFrame: Integer;
begin
  Result := FCurrentFrame;
end;

procedure TModelCommandStream.SetCurrentFrame(const AValue: Integer);
begin
  FCurrentFrame := AValue;
end;

function TModelCommandStream.GetMaxRecursionDepth: Integer;
begin
  Result := FMaxRecursionDepth;
end;

procedure TModelCommandStream.SetMaxRecursionDepth(const AValue: Integer);
begin
  FMaxRecursionDepth := AValue;
end;

function TModelCommandStream.GetFrameCount: Integer;
begin
  Result := Length(FFrames);
end;

function TModelCommandStream.GetFrame(const AIndex: Integer): Integer;
begin
  if (AIndex < 0) or (AIndex >= Length(FFrames)) then
    raise EModelsException.CreateFmt(SModelsInvalidFramePosition, [AIndex]);
  Result := FFrames[AIndex];
end;

procedure TModelCommandStream.Clear;
begin
  FCommands := nil;
  FCommandCount := 0;
  FCurrentFrame := 0;
  FRecursionDepth := 0;
  FFrames := nil;
end;

procedure TModelCommandStream.AddCommand(const ACommand: Integer; const AParam0, AParam1,
  AParam2, AParam3: Single);
begin
  if FCommandCount >= Length(FCommands) then
    SetLength(FCommands, Length(FCommands) + 16);
  FCommands[FCommandCount].Command := ACommand;
  FCommands[FCommandCount].Params[0] := AParam0;
  FCommands[FCommandCount].Params[1] := AParam1;
  FCommands[FCommandCount].Params[2] := AParam2;
  FCommands[FCommandCount].Params[3] := AParam3;
  FCommands[FCommandCount].Frame := FCurrentFrame;
  Inc(FCommandCount);
end;

procedure TModelCommandStream.IdentifyFrames;
var
  LFrames: TList<Integer>;
  LIndex, LFrame: Integer;
begin
  LFrames := TList<Integer>.Create;
  try
    for LIndex := 0 to FCommandCount - 1 do
    begin
      if not LFrames.Contains(FCommands[LIndex].Frame) then
        LFrames.Add(FCommands[LIndex].Frame);
      if FCommands[LIndex].Command = MODEL_CMD_CALLFRAME then
      begin
        LFrame := Round(FCommands[LIndex].Params[0]);
        if not LFrames.Contains(LFrame) then
          LFrames.Add(LFrame);
      end;
    end;
    LFrames.Sort;
    FFrames := LFrames.ToArray;
  finally
    LFrames.Free;
  end;
end;

function TModelCommandStream.IndexOfFrame(const AFrame: Integer): Integer;
var
  LFound: Integer;
begin
  if TArray.BinarySearch<Integer>(FFrames, AFrame, LFound) then
    Result := LFound
  else
    Result := -1;
end;

function TModelCommandStream.LoadFromBytes(const ABytes: TBytes): Boolean;
var
  LHeader, LCount: Integer;
begin
  Result := False;
  if Length(ABytes) < 2 * SizeOf(Integer) then
    raise EModelsException.CreateFmt(SModelsStreamTruncated, [Length(ABytes), 0]);
  Move(ABytes[0], LHeader, SizeOf(Integer));
  if LHeader <> DMX_MAGIC then
    Exit;
  Move(ABytes[SizeOf(Integer)], LCount, SizeOf(Integer));
  if LCount < 0 then
    Exit;
  if Int64(Length(ABytes)) < 2 * SizeOf(Integer) + Int64(LCount) * MODEL_COMMAND_SIZE then
    raise EModelsException.CreateFmt(SModelsStreamTruncated, [Length(ABytes), LCount]);
  SetLength(FCommands, LCount);
  FCommandCount := LCount;
  if LCount > 0 then
    Move(ABytes[2 * SizeOf(Integer)], FCommands[0], LCount * MODEL_COMMAND_SIZE);
  IdentifyFrames;
  Result := True;
end;

function TModelCommandStream.SaveToBytes: TBytes;
var
  LHeader: Integer;
begin
  SetLength(Result, 2 * SizeOf(Integer) + FCommandCount * MODEL_COMMAND_SIZE);
  LHeader := DMX_MAGIC;
  Move(LHeader, Result[0], SizeOf(Integer));
  Move(FCommandCount, Result[SizeOf(Integer)], SizeOf(Integer));
  if FCommandCount > 0 then
    Move(FCommands[0], Result[2 * SizeOf(Integer)], FCommandCount * MODEL_COMMAND_SIZE);
end;

procedure TModelCommandStream.Play(const AFrame: Integer; const ARenderer: IModelRenderer);
begin
  FRecursionDepth := 0;
  FRecursionFrames.Clear;
  PlayFrame(AFrame, ARenderer);
end;

procedure TModelCommandStream.PlayFrame(const AFrame: Integer; const ARenderer: IModelRenderer);
var
  LIndex, LFrameIndex: Integer;
  LCommand: PModelCommand;
begin
  if FRecursionDepth >= FMaxRecursionDepth then
    Exit;
  // a frame that is being drawn does not call itself, directly or from another
  if FRecursionFrames.Contains(AFrame) then
    Exit;
  FRecursionFrames.Add(AFrame);

  Inc(FRecursionDepth);
  for LIndex := 0 to FCommandCount - 1 do
  begin
    LCommand := @FCommands[LIndex];
    if AFrame <> LCommand.Frame then
      Continue;

    case LCommand.Command of
      MODEL_CMD_BEGIN:
        ARenderer.BeginPrimitive(Round(LCommand.Params[0]));
      MODEL_CMD_END:
        ARenderer.EndPrimitive;
      MODEL_CMD_TEXCOORD2F:
        ARenderer.TexCoord2f(LCommand.Params[0], LCommand.Params[1]);
      MODEL_CMD_VERTEX3F:
        ARenderer.Vertex3f(LCommand.Params[0], LCommand.Params[1], LCommand.Params[2]);
      MODEL_CMD_COLOR3F:
        ARenderer.Color3f(LCommand.Params[0], LCommand.Params[1], LCommand.Params[2]);
      MODEL_CMD_COLOR4F:
        ARenderer.Color4f(LCommand.Params[0], LCommand.Params[1], LCommand.Params[2],
          LCommand.Params[3]);
      MODEL_CMD_NORMAL3F:
        ARenderer.Normal3f(LCommand.Params[0], LCommand.Params[1], LCommand.Params[2]);
      MODEL_CMD_MATRIXMODE:
        ARenderer.MatrixMode(Round(LCommand.Params[0]));
      MODEL_CMD_PUSHMATRIX:
        ARenderer.PushMatrix;
      MODEL_CMD_POPMATRIX:
        ARenderer.PopMatrix;
      MODEL_CMD_TRANSLATEF:
        ARenderer.Translatef(LCommand.Params[0], LCommand.Params[1], LCommand.Params[2]);
      MODEL_CMD_ROTATEF:
        ARenderer.Rotatef(LCommand.Params[0], LCommand.Params[1], LCommand.Params[2],
          LCommand.Params[3]);
      MODEL_CMD_LOADIDENTITY:
        ARenderer.LoadIdentity;
      MODEL_CMD_SCALEF:
        ARenderer.Scalef(LCommand.Params[0], LCommand.Params[1], LCommand.Params[2]);
      MODEL_CMD_CALLFRAME:
        PlayFrame(Round(LCommand.Params[0]), ARenderer);
    end;
  end;

  LFrameIndex := FRecursionFrames.IndexOf(AFrame);
  if LFrameIndex >= 0 then
    FRecursionFrames.Delete(LFrameIndex);

  Dec(FRecursionDepth);
end;

end.

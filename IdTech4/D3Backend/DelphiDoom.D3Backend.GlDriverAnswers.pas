{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the answers of a quiet driver                  }
{                                                                              }
{  ID3GlDriverAnswers of a driver that never fails unless it is told to: the   }
{  queued answers first, then no error, the position -1 of a program without  }
{  an error, an empty text, and the texture names 1, 2, 3... of a new          }
{  context. Written for the repository.                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.GlDriverAnswers;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.D3Backend.GlDriverAnswers.Intf;

type
  /// <summary>
  ///   The answers of a driver without a context: every function takes the oldest queued answer of its kind (of its
  ///   name for glGetIntegerv and glGetString), otherwise the answer of a driver that has nothing to say
  /// </summary>
  TD3GlDriverAnswers = class(TInterfacedObject, ID3GlDriverAnswers)
  strict private
    FErrors: TQueue<Cardinal>;
    FIntegers: TObjectDictionary<Cardinal, TQueue<Integer>>;
    FStrings: TObjectDictionary<Cardinal, TQueue<AnsiString>>;
    FLastTexture: Cardinal;
  public
    /// <summary>A driver with no queued answer; the first texture is 1</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The next glGetError: the queued one, else GL_NO_ERROR</summary>
    function NextError: Cardinal;
    /// <summary>
    ///   The next glGetIntegerv of the name: the queued one, else -1 for GL_PROGRAM_ERROR_POSITION_ARB (a program
    ///   without an error) and 0 for the others
    /// </summary>
    function NextInteger(const AName: Cardinal): Integer;
    /// <summary>The next glGetString of the name: the queued one, else empty</summary>
    function NextString(const AName: Cardinal): AnsiString;
    /// <summary>The next texture name: one more than the last</summary>
    function NextTexture: Cardinal;
    /// <summary>Queues an answer of glGetError</summary>
    procedure QueueError(const AError: Cardinal);
    /// <summary>Queues an answer of glGetIntegerv for the name</summary>
    procedure QueueInteger(const AName: Cardinal; const AValue: Integer);
    /// <summary>Queues an answer of glGetString for the name</summary>
    procedure QueueString(const AName: Cardinal; const AText: AnsiString);
  end;

implementation

const
  // glext.h: GL_PROGRAM_ERROR_POSITION_ARB
  D3_GL_PROGRAM_ERROR_POSITION = $864B;

{ TD3GlDriverAnswers }

constructor TD3GlDriverAnswers.Create;
begin
  inherited Create;
  FErrors := TQueue<Cardinal>.Create;
  FIntegers := TObjectDictionary<Cardinal, TQueue<Integer>>.Create([doOwnsValues]);
  FStrings := TObjectDictionary<Cardinal, TQueue<AnsiString>>.Create([doOwnsValues]);
end;

destructor TD3GlDriverAnswers.Destroy;
begin
  FStrings.Free;
  FIntegers.Free;
  FErrors.Free;
  inherited Destroy;
end;

function TD3GlDriverAnswers.NextError: Cardinal;
begin
  if FErrors.Count > 0 then
    Result := FErrors.Dequeue
  else
    Result := 0;
end;

function TD3GlDriverAnswers.NextInteger(const AName: Cardinal): Integer;
var
  LQueue: TQueue<Integer>;
begin
  if FIntegers.TryGetValue(AName, LQueue) and (LQueue.Count > 0) then
    Result := LQueue.Dequeue
  else if AName = D3_GL_PROGRAM_ERROR_POSITION then
    Result := -1
  else
    Result := 0;
end;

function TD3GlDriverAnswers.NextString(const AName: Cardinal): AnsiString;
var
  LQueue: TQueue<AnsiString>;
begin
  if FStrings.TryGetValue(AName, LQueue) and (LQueue.Count > 0) then
    Result := LQueue.Dequeue
  else
    Result := '';
end;

function TD3GlDriverAnswers.NextTexture: Cardinal;
begin
  Inc(FLastTexture);
  Result := FLastTexture;
end;

procedure TD3GlDriverAnswers.QueueError(const AError: Cardinal);
begin
  FErrors.Enqueue(AError);
end;

procedure TD3GlDriverAnswers.QueueInteger(const AName: Cardinal; const AValue: Integer);
var
  LQueue: TQueue<Integer>;
begin
  if not FIntegers.TryGetValue(AName, LQueue) then
  begin
    LQueue := TQueue<Integer>.Create;
    FIntegers.Add(AName, LQueue);
  end;
  LQueue.Enqueue(AValue);
end;

procedure TD3GlDriverAnswers.QueueString(const AName: Cardinal; const AText: AnsiString);
var
  LQueue: TQueue<AnsiString>;
begin
  if not FStrings.TryGetValue(AName, LQueue) then
  begin
    LQueue := TQueue<AnsiString>.Create;
    FStrings.Add(AName, LQueue);
  end;
  LQueue.Enqueue(AText);
end;

end.

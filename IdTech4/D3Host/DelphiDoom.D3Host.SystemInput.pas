{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the input of the system: the buffered     }
{  device data and the queue of the events                                     }
{                                                                              }
{  Port of Doom 3 (id Software): of sys\win32\win_main.cpp (Sys_QueEvent,      }
{  Sys_GetEvent and the ring of MAX_QUED_EVENTS) and of sys\win32\             }
{  win_input.cpp (the buffers of DINPUT_BUFFERSIZE read by Sys_Poll*,          }
{  Sys_Return*, Sys_End* and the events that Sys_QueMouseEvents queues), over  }
{  an injected source of raw events instead of DirectInput and the window.     }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.SystemInput;

{$I DelphiDoom.D3Host.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Intf,
  DelphiDoom.D3Host.Input.Intf, DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.D3Host.InputFeed.Intf,
  DelphiDoom.D3Host.SystemEvents.Intf;

const
  /// <summary>DINPUT_BUFFERSIZE: the buffered data of a device; more before a poll is an overflow</summary>
  D3_INPUT_BUFFER_SIZE = 256;
  /// <summary>MAX_QUED_EVENTS: the ring of the events for the event loop</summary>
  D3_MAX_QUED_EVENTS = 256;

type
  /// <summary>
  ///   What the Win32 layer of Doom 3 does with the keyboard and the mouse, on a source of raw events: every
  ///   <c>GenerateEvents</c> (<c>Sys_GenerateEvents</c>, at the start of a frame) reads the source and writes each
  ///   event twice, as the window and DirectInput do: in the buffered data that the usercmd generator polls
  ///   (<c>ID3InputDevices</c>) and in the queue that the event loop reads (<c>ID3EventSource</c>). A key gives a
  ///   keyboard datum and <c>SE_KEY</c>; a mouse move a datum per axis and <c>SE_MOUSE</c> per axis; a mouse button
  ///   <c>M_ACTIONn</c> and <c>SE_KEY K_MOUSEn</c>; the wheel <c>M_DELTAZ</c> and a down and up <c>SE_KEY</c> per
  ///   notch; a character <c>SE_CHAR</c> only. A buffer that overflows is discarded at the next poll (as after
  ///   <c>DI_BUFFEROVERFLOW</c>); a full queue drops its oldest event with <c>Sys_QueEvent: overflow</c>.
  /// </summary>
  TD3SystemInput = class(TInterfacedObject, ID3InputDevices, ID3EventSource, ID3SystemEvents)
  strict private
    FFeed: ID3InputFeed;
    FState: TD3CommonState;
    FPrinter: ID3Printer;
    FKeyboard: TList<TPair<Integer, Boolean>>;
    FKeyboardBatch: TArray<TPair<Integer, Boolean>>;
    FKeyboardOverflow: Boolean;
    FMouse: TList<TPair<Integer, Integer>>;
    FMouseBatch: TArray<TPair<Integer, Integer>>;
    FMouseOverflow: Boolean;
    FQueue: array[0..D3_MAX_QUED_EVENTS - 1] of TD3SysEvent;
    FHead: Integer;
    FTail: Integer;
    FReceived: Integer;
    procedure AddKeyboard(const AKey: Integer; const ADown: Boolean);
    procedure AddMouse(const AAction, AValue: Integer);
    procedure QueEvent(const AType, AValue, AValue2: Integer);
    procedure Expand(const AEvent: TD3InputEvent);
  public
    /// <summary>The input on a source of raw events; raises <c>EArgumentNilException</c> without one</summary>
    constructor Create(const AFeed: ID3InputFeed);
    destructor Destroy; override;
    /// <summary>
    ///   The state whose frame number says which frame is read (<c>com_frameNumber + 1</c>) and the printer of the
    ///   overflow of the queue; both not owned, nil to detach. Before it the frame is 1 and nothing is printed.
    /// </summary>
    procedure Attach(const AState: TD3CommonState; const APrinter: ID3Printer);
    { ID3SystemEvents }
    /// <summary>Reads the events of the source for the current frame into the buffers and the queue</summary>
    procedure GenerateEvents;
    { ID3EventSource }
    /// <summary>Sys_GetEvent: the oldest event of the queue; <c>SE_NONE</c> when it is empty</summary>
    function GetEvent: TD3SysEvent;
    { ID3InputDevices }
    /// <summary>The keyboard data since the last poll (0 after an overflow, which discards them)</summary>
    function PollKeyboardEvents: Integer;
    /// <summary>A keyboard datum of the last poll: the key and whether it went down</summary>
    function ReturnKeyboardEvent(const AIndex: Integer; out AKey: Integer; out AState: Boolean): Boolean;
    /// <summary>Forgets the data of the last keyboard poll</summary>
    procedure EndKeyboardEvents;
    /// <summary>The mouse data since the last poll (0 after an overflow, which discards them)</summary>
    function PollMouseEvents: Integer;
    /// <summary>
    ///   A mouse datum of the last poll: <c>M_ACTION1..8</c>, <c>M_DELTAX</c>, <c>M_DELTAY</c> or <c>M_DELTAZ</c>
    /// </summary>
    function ReturnMouseEvent(const AIndex: Integer; out AAction: Integer; out AValue: Integer): Boolean;
    /// <summary>Forgets the data of the last mouse poll</summary>
    procedure EndMouseEvents;
    /// <summary>The raw events read from the source so far</summary>
    property Received: Integer read FReceived;
  end;

implementation

uses
  DelphiDoom.D3Host.Input.Types;

const
  SQueueOverflow = 'Sys_QueEvent: overflow' + #10;

constructor TD3SystemInput.Create(const AFeed: ID3InputFeed);
begin
  inherited Create;
  if not Assigned(AFeed) then
    raise EArgumentNilException.Create('AFeed');
  FFeed := AFeed;
  FKeyboard := TList<TPair<Integer, Boolean>>.Create;
  FMouse := TList<TPair<Integer, Integer>>.Create;
end;

destructor TD3SystemInput.Destroy;
begin
  FMouse.Free;
  FKeyboard.Free;
  inherited Destroy;
end;

procedure TD3SystemInput.Attach(const AState: TD3CommonState; const APrinter: ID3Printer);
begin
  FState := AState;
  FPrinter := APrinter;
end;

procedure TD3SystemInput.AddKeyboard(const AKey: Integer; const ADown: Boolean);
begin
  if FKeyboard.Count >= D3_INPUT_BUFFER_SIZE then
    FKeyboardOverflow := True
  else
    FKeyboard.Add(TPair<Integer, Boolean>.Create(AKey, ADown));
end;

procedure TD3SystemInput.AddMouse(const AAction, AValue: Integer);
begin
  if FMouse.Count >= D3_INPUT_BUFFER_SIZE then
    FMouseOverflow := True
  else
    FMouse.Add(TPair<Integer, Integer>.Create(AAction, AValue));
end;

procedure TD3SystemInput.QueEvent(const AType, AValue, AValue2: Integer);
begin
  if FHead - FTail >= D3_MAX_QUED_EVENTS then
  begin
    if Assigned(FPrinter) then
      FPrinter.Printf(SQueueOverflow);
    Inc(FTail);
  end;
  FQueue[FHead and (D3_MAX_QUED_EVENTS - 1)] := TD3SysEvent.Make(AType, AValue, AValue2);
  Inc(FHead);
end;

procedure TD3SystemInput.Expand(const AEvent: TD3InputEvent);
var
  LKey: Integer;
  LNotch: Integer;
begin
  case AEvent.Kind of
    iekKey:
      begin
        AddKeyboard(AEvent.Value, AEvent.Value2 <> 0);
        QueEvent(SE_KEY, AEvent.Value, Ord(AEvent.Value2 <> 0));
      end;
    iekChar:
      QueEvent(SE_CHAR, AEvent.Value, 0);
    iekMouseMove:
      begin
        // DirectInput gives one datum per axis
        if AEvent.Value <> 0 then
        begin
          AddMouse(M_DELTAX, AEvent.Value);
          QueEvent(SE_MOUSE, AEvent.Value, 0);
        end;
        if AEvent.Value2 <> 0 then
        begin
          AddMouse(M_DELTAY, AEvent.Value2);
          QueEvent(SE_MOUSE, 0, AEvent.Value2);
        end;
      end;
    iekMouseButton:
      begin
        AddMouse(M_ACTION1 + AEvent.Value - 1, Ord(AEvent.Value2 <> 0));
        QueEvent(SE_KEY, K_MOUSE1 + AEvent.Value - 1, Ord(AEvent.Value2 <> 0));
      end;
    iekWheel:
      if AEvent.Value <> 0 then
      begin
        AddMouse(M_DELTAZ, AEvent.Value);
        // mouse wheel actions are impulses, without a specific up / down
        if AEvent.Value < 0 then
          LKey := K_MWHEELDOWN
        else
          LKey := K_MWHEELUP;
        for LNotch := 1 to Abs(AEvent.Value) do
        begin
          QueEvent(SE_KEY, LKey, 1);
          QueEvent(SE_KEY, LKey, 0);
        end;
      end;
  end;
end;

procedure TD3SystemInput.GenerateEvents;
var
  LFrame: Integer;
  LEvent: TD3InputEvent;
begin
  LFrame := 1;
  if Assigned(FState) then
    LFrame := FState.FrameNumber + 1;
  for LEvent in FFeed.Poll(LFrame) do
  begin
    Inc(FReceived);
    Expand(LEvent);
  end;
end;

function TD3SystemInput.GetEvent: TD3SysEvent;
begin
  // return if we have data
  if FHead > FTail then
  begin
    Inc(FTail);
    Exit(FQueue[(FTail - 1) and (D3_MAX_QUED_EVENTS - 1)]);
  end;
  // return the empty event
  Result := TD3SysEvent.Make(SE_NONE, 0, 0);
end;

function TD3SystemInput.PollKeyboardEvents: Integer;
begin
  // after an overflow the data are lost: the device is acquired again and the garbage is nuked
  if FKeyboardOverflow then
  begin
    FKeyboardOverflow := False;
    FKeyboard.Clear;
  end;
  FKeyboardBatch := FKeyboard.ToArray;
  FKeyboard.Clear;
  Result := Length(FKeyboardBatch);
end;

function TD3SystemInput.ReturnKeyboardEvent(const AIndex: Integer; out AKey: Integer; out AState: Boolean): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex < Length(FKeyboardBatch));
  if Result then
  begin
    AKey := FKeyboardBatch[AIndex].Key;
    AState := FKeyboardBatch[AIndex].Value;
  end
  else
  begin
    AKey := 0;
    AState := False;
  end;
end;

procedure TD3SystemInput.EndKeyboardEvents;
begin
  FKeyboardBatch := nil;
end;

function TD3SystemInput.PollMouseEvents: Integer;
begin
  if FMouseOverflow then
  begin
    FMouseOverflow := False;
    FMouse.Clear;
  end;
  FMouseBatch := FMouse.ToArray;
  FMouse.Clear;
  Result := Length(FMouseBatch);
end;

function TD3SystemInput.ReturnMouseEvent(const AIndex: Integer; out AAction: Integer; out AValue: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex < Length(FMouseBatch));
  if Result then
  begin
    AAction := FMouseBatch[AIndex].Key;
    AValue := FMouseBatch[AIndex].Value;
  end
  else
  begin
    AAction := 0;
    AValue := 0;
  end;
end;

procedure TD3SystemInput.EndMouseEvents;
begin
  FMouseBatch := nil;
end;

end.

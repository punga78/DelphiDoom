{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - the mixing on the sound card               }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later. It stands for the write path of idAudioHardware         }
{  (sound\snd_local.h) over the PCM output of Framework\Sistema\GameHost.      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.PcmDeviceOutput;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, System.Classes, System.SyncObjs, DelphiDoom.GameHost.Audio.Intf, DelphiDoom.D3Sound.Output.Intf;

type
  /// <summary>
  ///   The device of the mixing on a PCM output of the machine (two speakers, 16 bit, 44100 Hz). The mixing pushes
  ///   whole blocks (<c>Write</c>); the output pulls bytes from its own thread (<c>Render</c>). Between them a queue
  ///   of a few blocks: when it is full <c>Write</c> waits for the output to play some (so a program that mixes
  ///   faster than real time goes at the pace of the sound card), at most the time given, after which the block is
  ///   dropped. When the queue is empty the output plays silence. <c>NeedsBlock</c> says when the queue holds less
  ///   than its lead (one block less than the queue): a program slower than real time mixes the next blocks then, so
  ///   the card always has something to play. The output is given (an interface: a fake in the tests) and is opened
  ///   by <c>Open</c>; <c>Close</c> lets the queue play out and closes it
  /// </summary>
  TD3PcmDeviceSoundOutput = class(TInterfacedObject, ID3SoundOutput, IGameHostPcmSource)
  strict private
    const
      SPEAKERS = 2;
      FREQUENCY = 44100;
      BLOCK_VALUES = 4096 * SPEAKERS;
    var
      FDevice: IGameHostPcmOutput;
      FLock: TCriticalSection;
      FPlayed: TEvent;
      FQueue: TArray<SmallInt>;
      FHead: Integer;
      FCount: Integer;
      FWaitMilliseconds: Cardinal;
      FOpen: Boolean;
      FStarted: Boolean;
      FStarved: Boolean;
      FDroppedBlocks: Integer;
      FUnderruns: Integer;
      FQueuedBlocks: Integer;
    function TryPush(const ASamples: PSmallInt; const ACount: Integer): Boolean;
  public
    /// <summary>
    ///   Over that output (raises <c>EArgumentNilException</c> if nil), with a queue of AQueueBlocks blocks of 4096
    ///   frames and a <c>Write</c> that waits at most AWaitMilliseconds when the queue is full
    /// </summary>
    constructor Create(const ADevice: IGameHostPcmOutput; const AQueueBlocks: Integer = 4;
      const AWaitMilliseconds: Cardinal = 2000);
    /// <summary>Closes the output</summary>
    destructor Destroy; override;
    /// <summary>Opens the output at 44100 Hz with this object as its source; false if there is no sound card</summary>
    function Open: Boolean;
    /// <summary>
    ///   Waits until the queue has been played (at most the time of the queue and the wait of the constructor), then
    ///   closes the output; harmless when it is not open
    /// </summary>
    procedure Close;
    /// <summary>Two speakers: the output is stereo</summary>
    function GetNumberOfSpeakers: Integer;
    /// <summary>Queues the block; waits while the queue is full; a block that does not fit is dropped</summary>
    procedure Write(const ASamples: PSmallInt; const ACount: Integer);
    /// <summary>The thread of the output: the queued samples, then silence</summary>
    procedure Render(ABuffer: PByte; AByteCount: Integer);
    /// <summary>
    ///   True when the output is open and the queue holds less than its lead: the blocks of the queue but one, so
    ///   that a block written now never waits (with one block of queue: when it is empty)
    /// </summary>
    function NeedsBlock: Boolean;
    /// <summary>The samples (both speakers) queued and not played yet</summary>
    function PendingValues: Integer;
    /// <summary>True between a successful <c>Open</c> and <c>Close</c></summary>
    property IsOpen: Boolean read FOpen;
    /// <summary>The blocks queued</summary>
    property QueuedBlocks: Integer read FQueuedBlocks;
    /// <summary>The blocks dropped (output closed, or full for longer than the wait)</summary>
    property DroppedBlocks: Integer read FDroppedBlocks;
    /// <summary>
    ///   The holes in the sound: the times a block arrived after the queue had run dry (the silence before the first
    ///   block and after the last one is not a hole)
    /// </summary>
    property Underruns: Integer read FUnderruns;
  end;

implementation

{$POINTERMATH ON}

const
  SDeviceNil = 'ADevice';

{ TD3PcmDeviceSoundOutput }

constructor TD3PcmDeviceSoundOutput.Create(const ADevice: IGameHostPcmOutput; const AQueueBlocks: Integer;
  const AWaitMilliseconds: Cardinal);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SDeviceNil);
  FDevice := ADevice;
  FLock := TCriticalSection.Create;
  FPlayed := TEvent.Create(nil, False, False, '');
  if AQueueBlocks < 1 then
    SetLength(FQueue, BLOCK_VALUES)
  else
    SetLength(FQueue, AQueueBlocks * BLOCK_VALUES);
  FWaitMilliseconds := AWaitMilliseconds;
end;

destructor TD3PcmDeviceSoundOutput.Destroy;
begin
  Close;
  FPlayed.Free;
  FLock.Free;
  inherited Destroy;
end;

function TD3PcmDeviceSoundOutput.Open: Boolean;
begin
  if FOpen then
    Exit(True);
  // the output keeps the source as a weak reference: this object lives until Close has returned
  FOpen := FDevice.Open(FREQUENCY, Self);
  Result := FOpen;
end;

procedure TD3PcmDeviceSoundOutput.Close;
var
  LLimit: UInt64;
begin
  if not FOpen then
    Exit;
  // the queue plays out: at most its length in time plus the wait
  LLimit := TThread.GetTickCount64 + UInt64(Length(FQueue) div SPEAKERS * 1000 div FREQUENCY) + FWaitMilliseconds;
  while (PendingValues > 0) and FDevice.IsOpen and (TThread.GetTickCount64 < LLimit) do
    FPlayed.WaitFor(50);
  FOpen := False;
  FDevice.Close;
  // a Write that waits stops waiting
  FPlayed.SetEvent;
end;

function TD3PcmDeviceSoundOutput.GetNumberOfSpeakers: Integer;
begin
  Result := SPEAKERS;
end;

function TD3PcmDeviceSoundOutput.PendingValues: Integer;
begin
  FLock.Enter;
  try
    Result := FCount;
  finally
    FLock.Leave;
  end;
end;

function TD3PcmDeviceSoundOutput.NeedsBlock: Boolean;
var
  LLead: Integer;
begin
  if not FOpen then
    Exit(False);
  LLead := Length(FQueue) - BLOCK_VALUES;
  if LLead < BLOCK_VALUES then
    Result := PendingValues = 0
  else
    Result := PendingValues < LLead;
end;

function TD3PcmDeviceSoundOutput.TryPush(const ASamples: PSmallInt; const ACount: Integer): Boolean;
var
  LTail: Integer;
  LFirst: Integer;
begin
  FLock.Enter;
  try
    Result := Length(FQueue) - FCount >= ACount;
    if not Result then
      Exit;
    LTail := (FHead + FCount) mod Length(FQueue);
    LFirst := Length(FQueue) - LTail;
    if LFirst > ACount then
      LFirst := ACount;
    Move(ASamples^, FQueue[LTail], LFirst * SizeOf(SmallInt));
    if ACount > LFirst then
      Move(ASamples[LFirst], FQueue[0], (ACount - LFirst) * SizeOf(SmallInt));
    Inc(FCount, ACount);
    FStarted := True;
    // the output played silence since the last block: this one comes after a hole
    if FStarved then
      Inc(FUnderruns);
    FStarved := False;
  finally
    FLock.Leave;
  end;
end;

procedure TD3PcmDeviceSoundOutput.Write(const ASamples: PSmallInt; const ACount: Integer);
var
  LLimit: UInt64;
begin
  if (ACount <= 0) or (ACount > Length(FQueue)) or not FOpen then
  begin
    Inc(FDroppedBlocks);
    Exit;
  end;
  LLimit := TThread.GetTickCount64 + FWaitMilliseconds;
  while not TryPush(ASamples, ACount) do
    if (not FOpen) or (TThread.GetTickCount64 >= LLimit) or (FPlayed.WaitFor(50) = wrError) then
    begin
      Inc(FDroppedBlocks);
      Exit;
    end;
  Inc(FQueuedBlocks);
end;

procedure TD3PcmDeviceSoundOutput.Render(ABuffer: PByte; AByteCount: Integer);
var
  LWanted: Integer;
  LTaken: Integer;
  LFirst: Integer;
  LTarget: PSmallInt;
begin
  LTarget := PSmallInt(ABuffer);
  LWanted := AByteCount div SizeOf(SmallInt);
  FLock.Enter;
  try
    LTaken := FCount;
    if LTaken > LWanted then
      LTaken := LWanted;
    LFirst := Length(FQueue) - FHead;
    if LFirst > LTaken then
      LFirst := LTaken;
    if LFirst > 0 then
      Move(FQueue[FHead], LTarget^, LFirst * SizeOf(SmallInt));
    if LTaken > LFirst then
      Move(FQueue[0], LTarget[LFirst], (LTaken - LFirst) * SizeOf(SmallInt));
    FHead := (FHead + LTaken) mod Length(FQueue);
    Dec(FCount, LTaken);
    if FStarted and (LTaken < LWanted) then
      FStarved := True;
  finally
    FLock.Leave;
  end;
  if LTaken < LWanted then
    FillChar(LTarget[LTaken], (LWanted - LTaken) * SizeOf(SmallInt), 0);
  FPlayed.SetEvent;
end;

end.

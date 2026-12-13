{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the DMA of the sound on a PCM output        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Sound.Device;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Audio.Q3.Types, DelphiDoom.Audio.Q3.Intf, DelphiDoom.GameHost.Audio.Intf,
  DelphiDoom.Quake3.Sound.Intf;

const
  /// <summary>dma.speed of win_snd.c</summary>
  Q3_SOUND_SPEED = 22050;
  /// <summary>dma.samples of win_snd.c: the mono samples of a buffer of 64 KB</summary>
  Q3_SOUND_DMA_SAMPLES = 32768;

type
  /// <summary>
  ///   The secondary buffer of DirectSound (win_snd.c) without DirectSound: a ring of 16 bit stereo samples at
  ///   22050 Hz that the mixer writes on the thread of the game and the output reads on its own thread. The read
  ///   position is what SNDDMA_GetDMAPos answers
  /// </summary>
  /// <remarks>
  ///   The output runs at twice the rate and every frame of the ring is played twice: its queue of buffers holds
  ///   half the time. What has been read is cleared, so that a loop that stalls (the loading of a level) is heard
  ///   as silence and not as the same second and a half over and over, as the DirectSound buffer of the C does
  /// </remarks>
  TQ3PcmSoundDevice = class(TInterfacedObject, IQ3SoundDevice, IQ3OutputSoundDevice, IGameHostPcmSource)
  strict private
    FOutput: IGameHostPcmOutput;
    FRing: TArray<SmallInt>;
    // the frames of the output already read, modulo two times the frames of the ring
    FCursor: Integer;
  public
    /// <summary>The output of the machine, closed</summary>
    constructor Create(const AOutput: IGameHostPcmOutput);
    destructor Destroy; override;
    /// <inheritdoc/>
    function Open: Boolean;
    /// <inheritdoc/>
    procedure Close;
    /// <inheritdoc/>
    function GetDma: TQ3DmaInfo;
    /// <inheritdoc/>
    function GetBuffer: PByte;
    /// <inheritdoc/>
    function GetPosition: Integer;
    /// <inheritdoc/>
    procedure BeginPainting;
    /// <inheritdoc/>
    procedure Submit;
    /// <summary>IGameHostPcmSource: called by the thread of the output</summary>
    procedure Render(ABuffer: PByte; AByteCount: Integer);
  end;

implementation

uses
  System.SysUtils, System.SyncObjs;

const
  RING_FRAMES = Q3_SOUND_DMA_SAMPLES div 2;
  OUTPUT_PER_FRAME = 2;
  CURSOR_MASK = RING_FRAMES * OUTPUT_PER_FRAME - 1;
  BYTES_PER_FRAME = 4;

{ TQ3PcmSoundDevice }

constructor TQ3PcmSoundDevice.Create(const AOutput: IGameHostPcmOutput);
begin
  inherited Create;
  if not Assigned(AOutput) then
    raise EArgumentNilException.Create('AOutput');
  FOutput := AOutput;
  // never resized: the output thread holds addresses inside it
  SetLength(FRing, Q3_SOUND_DMA_SAMPLES);
end;

destructor TQ3PcmSoundDevice.Destroy;
begin
  Close;
  inherited Destroy;
end;

function TQ3PcmSoundDevice.Open: Boolean;
begin
  Result := FOutput.Open(Q3_SOUND_SPEED * OUTPUT_PER_FRAME, Self);
end;

procedure TQ3PcmSoundDevice.Close;
begin
  if Assigned(FOutput) then
    FOutput.Close;
end;

function TQ3PcmSoundDevice.GetDma: TQ3DmaInfo;
begin
  Result.Channels := 2;
  Result.Samples := Q3_SOUND_DMA_SAMPLES;
  Result.SampleBits := 16;
  Result.Speed := Q3_SOUND_SPEED;
  Result.SubmissionChunk := 1;
end;

function TQ3PcmSoundDevice.GetBuffer: PByte;
begin
  Result := PByte(@FRing[0]);
end;

function TQ3PcmSoundDevice.GetPosition: Integer;
begin
  // in mono samples, as SNDDMA_GetDMAPos
  Result := (TInterlocked.CompareExchange(FCursor, 0, 0) div OUTPUT_PER_FRAME) * 2;
end;

procedure TQ3PcmSoundDevice.BeginPainting;
begin
  // the ring is always writable: nothing to lock
end;

procedure TQ3PcmSoundDevice.Submit;
begin
  // the output reads the ring on its own
end;

procedure TQ3PcmSoundDevice.Render(ABuffer: PByte; AByteCount: Integer);
var
  LOut: PSmallInt;
  LIndex, LCursor, LSample: Integer;
begin
  LOut := PSmallInt(ABuffer);
  LCursor := FCursor;
  for LIndex := 1 to AByteCount div BYTES_PER_FRAME do
  begin
    LSample := (LCursor div OUTPUT_PER_FRAME) * 2;
    LOut^ := FRing[LSample];
    Inc(LOut);
    LOut^ := FRing[LSample + 1];
    Inc(LOut);
    // the last time the frame is read it is cleared
    if LCursor mod OUTPUT_PER_FRAME = OUTPUT_PER_FRAME - 1 then
    begin
      FRing[LSample] := 0;
      FRing[LSample + 1] := 0;
    end;
    LCursor := (LCursor + 1) and CURSOR_MASK;
  end;
  TInterlocked.Exchange(FCursor, LCursor);
end;

end.

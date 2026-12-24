{******************************************************************************}
{                                                                              }
{  DelphiDoom: OpenGL call recorder - the session the thunks write to          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.OpenGl.Recorder.Session;

{$I DelphiDoom.OpenGl.Recorder.inc}

// A thunk is a plain procedure with the signature of a GL function: it cannot receive an object, so
// the recorder it writes to has to be reachable without one: it is a class variable of this unit,
// set only by a test executable (Hook.pas, GLRECORD). The calls are made by the thread of the GL
// context, so there is no locking.

interface

uses
  DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.Types;

/// <summary>Starts to send the calls of the thunks to ARecorder</summary>
procedure GlSessionStart(const ARecorder: IGlCallRecorder);

/// <summary>Stops: the thunks go on calling the original functions and write nothing</summary>
procedure GlSessionStop;

/// <summary>Called by a thunk before it calls the original function</summary>
procedure GlSessionRecord(const AName: string; const AValues: array of TGlValue);

implementation

uses
  System.SysUtils,
  DelphiDoom.OpenGl.Recorder.Encoder;

type
  TGlRecorderSessionState = class sealed
  public
    class var
      Recorder: IGlCallRecorder;
      Encoder: TGlCallEncoder;
  end;

procedure GlSessionStart(const ARecorder: IGlCallRecorder);
begin
  GlSessionStop;
  TGlRecorderSessionState.Recorder := ARecorder;
  TGlRecorderSessionState.Encoder := TGlCallEncoder.Create;
end;

procedure GlSessionStop;
begin
  TGlRecorderSessionState.Recorder := nil;
  FreeAndNil(TGlRecorderSessionState.Encoder);
end;

procedure GlSessionRecord(const AName: string; const AValues: array of TGlValue);
begin
  // outside a frame the call is not encoded at all, but the state that the encoder follows
  // (unpack alignment, client arrays) has to see every call: it is encoded and thrown away
  if Assigned(TGlRecorderSessionState.Recorder) and Assigned(TGlRecorderSessionState.Encoder) then
    TGlRecorderSessionState.Recorder.Call(TGlRecorderSessionState.Encoder.Encode(AName, AValues));
end;

initialization

finalization
  GlSessionStop;

end.

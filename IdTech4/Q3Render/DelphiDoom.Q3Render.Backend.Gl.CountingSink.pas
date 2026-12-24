{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - a sink that counts what another one gets   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Backend.Gl.CountingSink;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.OpenGl.Recorder.Intf, DelphiDoom.Q3Render.Backend.Gl;

type
  /// <summary>
  ///   Gives every call to another sink and its name to a recorder, so that a counter still counts the calls of a
  ///   frame when they go to a GL context. Only the name is passed: no argument is formatted or hashed
  /// </summary>
  TQ3GlCountingSink = class(TInterfacedObject, IQ3GlSink)
  strict private
    FInner: IQ3GlSink;
    FCounter: IGlCallRecorder;
  public
    /// <summary>Neither may be nil</summary>
    constructor Create(const AInner: IQ3GlSink; const ACounter: IGlCallRecorder);
    /// <inheritdoc/>
    procedure Call(const AName: string; const AArguments: array of TQ3GlArg);
    /// <inheritdoc/>
    function ReadDepth(AX, AY: Integer): Single;
  end;

implementation

constructor TQ3GlCountingSink.Create(const AInner: IQ3GlSink; const ACounter: IGlCallRecorder);
begin
  inherited Create;
  if not Assigned(AInner) then
    raise EArgumentNilException.Create('AInner');
  if not Assigned(ACounter) then
    raise EArgumentNilException.Create('ACounter');
  FInner := AInner;
  FCounter := ACounter;
end;

procedure TQ3GlCountingSink.Call(const AName: string; const AArguments: array of TQ3GlArg);
begin
  FInner.Call(AName, AArguments);
  FCounter.Call(AName);
end;

function TQ3GlCountingSink.ReadDepth(AX, AY: Integer): Single;
begin
  Result := FInner.ReadDepth(AX, AY);
  FCounter.Call('glReadPixels');
end;

end.

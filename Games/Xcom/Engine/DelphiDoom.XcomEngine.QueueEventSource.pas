{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - an event source fed by the program        }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.QueueEventSource;

{$I DelphiDoom.XcomEngine.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Intf;

type
  /// <summary>
  ///   IXcomEventSource with a queue: the events are put in by the window procedure of the real window, or by a test
  ///   or a script of screenshots. It keeps the mouse position and the buttons that the events it gave say
  /// </summary>
  TXcomQueueEventSource = class(TInterfacedObject, IXcomEventSource)
  strict private
    FQueue: TQueue<TXcomInputEvent>;
    FMouseX: Integer;
    FMouseY: Integer;
    FButtons: Integer;
    FModifiers: Integer;
  public
    /// <summary>Creates an empty event queue.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Adds an event to the end of the queue.</summary>
    procedure Enqueue(const AEvent: TXcomInputEvent);
    /// <summary>Takes the oldest event from the queue; returns False when it is empty.</summary>
    function Poll(out AEvent: TXcomInputEvent): Boolean;
    /// <summary>Returns the mouse position and the pressed buttons.</summary>
    function MouseState(out AX, AY: Integer): Integer;
    /// <summary>Returns the current keyboard modifiers.</summary>
    function ModifierState: Integer;
    /// <summary>Moves the mouse position to the given point.</summary>
    procedure WarpMouse(AX, AY: Integer);
    /// <summary>Sets the keyboard modifiers reported.</summary>
    procedure SetModifiers(AModifiers: Integer);
    /// <summary>Returns the number of events waiting in the queue.</summary>
    function Pending: Integer;
  end;

implementation

constructor TXcomQueueEventSource.Create;
begin
  inherited Create;
  FQueue := TQueue<TXcomInputEvent>.Create;
end;

destructor TXcomQueueEventSource.Destroy;
begin
  FQueue.Free;
  inherited Destroy;
end;

procedure TXcomQueueEventSource.WarpMouse(AX, AY: Integer);
var
  LEvent: TXcomInputEvent;
begin
  // SDL generates a motion event for the new position
  LEvent := TXcomInputEvent.Make(ekMouseMotion);
  LEvent.X := AX;
  LEvent.Y := AY;
  FQueue.Enqueue(LEvent);
end;

procedure TXcomQueueEventSource.Enqueue(const AEvent: TXcomInputEvent);
begin
  FQueue.Enqueue(AEvent);
end;

function TXcomQueueEventSource.Poll(out AEvent: TXcomInputEvent): Boolean;
begin
  Result := FQueue.Count > 0;
  if not Result then
    Exit;
  AEvent := FQueue.Dequeue;
  case AEvent.Kind of
    ekMouseMotion:
      begin
        FMouseX := AEvent.X;
        FMouseY := AEvent.Y;
      end;
    ekMouseDown:
      begin
        FMouseX := AEvent.X;
        FMouseY := AEvent.Y;
        FButtons := FButtons or (1 shl (AEvent.Button - 1));
      end;
    ekMouseUp:
      begin
        FMouseX := AEvent.X;
        FMouseY := AEvent.Y;
        FButtons := FButtons and not (1 shl (AEvent.Button - 1));
      end;
  end;
end;

function TXcomQueueEventSource.MouseState(out AX, AY: Integer): Integer;
begin
  AX := FMouseX;
  AY := FMouseY;
  Result := FButtons;
end;

function TXcomQueueEventSource.ModifierState: Integer;
begin
  Result := FModifiers;
end;

procedure TXcomQueueEventSource.SetModifiers(AModifiers: Integer);
begin
  FModifiers := AModifiers;
end;

function TXcomQueueEventSource.Pending: Integer;
begin
  Result := FQueue.Count;
end;

end.

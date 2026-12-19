{******************************************************************************}
{                                                                              }
{  DelphiDoom: specials library - the registry                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Specials.Registry;

interface

uses
  System.Generics.Collections, DelphiDoom.Specials.Intf;

type
  /// <summary>The registry on a dictionary</summary>
  TSpecialRegistry = class(TInterfacedObject, ISpecialRegistry)
  private
    FHandlers: TDictionary<Integer, TSpecialHandler>;
  public
    /// <summary>Creates an empty registry with no handlers.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    /// Registers an anonymous handler for a special number; raises ESpecialRegistryException when the handler is nil or the number is already registered.
    /// </summary>
    procedure Register(ANumber: Integer; const AHandler: TSpecialHandler); overload;
    /// <summary>
    /// Registers a plain function handler for a special number; raises ESpecialRegistryException when it is nil or the number is already registered.
    /// </summary>
    procedure Register(ANumber: Integer; const AHandler: TSpecialProc); overload;
    /// <summary>True when a handler is registered for the special number.</summary>
    function Contains(ANumber: Integer): Boolean;
    /// <summary>
    /// Runs the handler of the special in the context and returns its result; returns False when no handler is registered.
    /// </summary>
    function Execute(const AContext: TSpecialContext): Boolean;
    /// <summary>Returns the registered special numbers in ascending order.</summary>
    function Numbers: TArray<Integer>;
  end;

implementation

uses
  System.SysUtils, System.Generics.Defaults;

resourcestring
  SSpecialAlreadyRegistered = 'The special %d is already registered';
  SSpecialWithoutHandler = 'The special %d has no handler';

{ TSpecialRegistry }

constructor TSpecialRegistry.Create;
begin
  inherited Create;
  FHandlers := TDictionary<Integer, TSpecialHandler>.Create;
end;

destructor TSpecialRegistry.Destroy;
begin
  FHandlers.Free;
  inherited Destroy;
end;

procedure TSpecialRegistry.Register(ANumber: Integer; const AHandler: TSpecialHandler);
begin
  if not Assigned(AHandler) then
    raise ESpecialRegistryException.CreateFmt(SSpecialWithoutHandler, [ANumber]);
  if FHandlers.ContainsKey(ANumber) then
    raise ESpecialRegistryException.CreateFmt(SSpecialAlreadyRegistered, [ANumber]);
  FHandlers.Add(ANumber, AHandler);
end;

procedure TSpecialRegistry.Register(ANumber: Integer; const AHandler: TSpecialProc);
var
  LHandler: TSpecialHandler;
begin
  if not Assigned(AHandler) then
    raise ESpecialRegistryException.CreateFmt(SSpecialWithoutHandler, [ANumber]);
  LHandler :=
    function(const AContext: TSpecialContext): Boolean
    begin
      Result := AHandler(AContext);
    end;
  Register(ANumber, LHandler);
end;

function TSpecialRegistry.Contains(ANumber: Integer): Boolean;
begin
  Result := FHandlers.ContainsKey(ANumber);
end;

function TSpecialRegistry.Execute(const AContext: TSpecialContext): Boolean;
var
  LHandler: TSpecialHandler;
begin
  if FHandlers.TryGetValue(AContext.Special, LHandler) then
    Result := LHandler(AContext)
  else
    Result := False;
end;

function TSpecialRegistry.Numbers: TArray<Integer>;
begin
  Result := FHandlers.Keys.ToArray;
  TArray.Sort<Integer>(Result);
end;

end.

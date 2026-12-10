{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - around a client with no screen         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientNullSystem;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Q3Host.Client.Intf;

type
  /// <summary>
  ///   IQ3HostClientSystem without a screen: nothing to update, no clipboard, and as much free hunk as the modules
  ///   may ask for
  /// </summary>
  TQ3NullClientSystem = class(TInterfacedObject, IQ3HostClientSystem)
  strict private
    const
      FREE_MEMORY = 64 * 1024 * 1024;
  public
    /// <inheritdoc/>
    function MemoryRemaining: Integer;
    /// <inheritdoc/>
    procedure UpdateScreen;
    /// <inheritdoc/>
    function ClipboardText: AnsiString;
  end;

implementation

{ TQ3NullClientSystem }

function TQ3NullClientSystem.MemoryRemaining: Integer;
begin
  Result := FREE_MEMORY;
end;

procedure TQ3NullClientSystem.UpdateScreen;
begin
  // no screen
end;

function TQ3NullClientSystem.ClipboardText: AnsiString;
begin
  Result := '';
end;

end.

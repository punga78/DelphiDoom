{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the "centerview" command                    }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): IN_CenterView   }
{  (cl_input.c).                                                               }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.CenterViewCommand;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Quake3.Input.Intf;

type
  /// <summary>
  ///   "centerview" asks, the maker of the commands centres the view at the next one: the view angles are its own.
  ///   The command buffer runs before the command is made, as in the C, so nothing comes between them
  /// </summary>
  TQ3CenterViewCommand = class(TInterfacedObject, IQ3ViewCentering)
  strict private
    FAsked: Boolean;
  public
    /// <summary>The command: the object must live as long as the console it is registered on</summary>
    procedure CenterView;
    /// <inheritdoc/>
    function TakeRequest: Boolean;
  end;

implementation

{ TQ3CenterViewCommand }

procedure TQ3CenterViewCommand.CenterView;
begin
  FAsked := True;
end;

function TQ3CenterViewCommand.TakeRequest: Boolean;
begin
  Result := FAsked;
  FAsked := False;
end;

end.

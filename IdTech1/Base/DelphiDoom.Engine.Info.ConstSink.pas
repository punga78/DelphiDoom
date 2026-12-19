//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit DelphiDoom.Engine.Info.ConstSink;

interface

uses
  DelphiDoom.Info.Intf;

type
  /// <summary>The names of the groups that are added while a patch is read become constants of the scripts (SC_AddConst)</summary>
  TEngineInfoConstSink = class(TInterfacedObject, IInfoConstSink)
  public
    /// <summary>
    ///   Registers AName with value AValue as a script constant (SC_AddConst), so scripts can use the group names
    ///   created while a patch is read.
    /// </summary>
    procedure AddConst(const AName: string; const AValue: Integer);
  end;

implementation

uses
  sc_consts;

{ TEngineInfoConstSink }

procedure TEngineInfoConstSink.AddConst(const AName: string; const AValue: Integer);
begin
  TScriptConstRoutines.SC_AddConst(AName, AValue);
end;

end.

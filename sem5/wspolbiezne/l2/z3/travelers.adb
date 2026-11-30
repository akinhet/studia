with Ada.Text_IO; use Ada.Text_IO;
with Ada.Numerics.Float_Random; use Ada.Numerics.Float_Random;
with Random_Seeds; use Random_Seeds;
with Ada.Real_Time; use Ada.Real_Time;
with Ada.Characters.Handling; use Ada.Characters.Handling;

procedure Travelers is

  -- Travelers moving on the board

  Nr_Of_Travelers : constant Integer := 15;

  Min_Steps : constant Integer := 10;
  Max_Steps : constant Integer := 100;

  Min_Delay : constant Duration := 0.01;
  Max_Delay : constant Duration := 0.05;
  Timeout   : constant Duration := Max_Delay * 2;

  -- Wild locators

  Max_Wild_Locators : constant Integer := 10;

  Min_Wild_Lifetime : constant Duration := 0.2;
  Max_Wild_Lifetime : constant Duration := 1.0;

  Max_Spawn_Delay  : constant Duration := 0.8;
  Cell_Check_Delay : constant Duration := 0.01;

  -- Traps

  Nr_Of_Traps : constant Integer := 10;
  Trap_Delay  : constant Duration := 0.05;

  -- 2D Board with torus topology

  Board_Width  : constant Integer := 15;
  Board_Height : constant Integer := 15;

  -- Timing

  Start_Time : Time := Clock;

  -- Random seeds

  Seeds : Seed_Array_Type(1 .. Nr_Of_Travelers) :=
    Make_Seeds(Nr_Of_Travelers);

  Cell_Seeds : Seed_Array_Type(1 .. Board_Width * Board_Height) :=
    Make_Seeds(Board_Width * Board_Height);

  -- Positions on the board

  type Position_Type is record
    X : Integer range 0 .. Board_Width - 1;
    Y : Integer range 0 .. Board_Height - 1;
  end record;

  -- Elementary steps

  procedure Move_Down(Position : in out Position_Type) is
  begin
    Position.Y := (Position.Y + 1) mod Board_Height;
  end Move_Down;

  procedure Move_Up(Position : in out Position_Type) is
  begin
    Position.Y :=
      (Position.Y + Board_Height - 1) mod Board_Height;
  end Move_Up;

  procedure Move_Right(Position : in out Position_Type) is
  begin
    Position.X := (Position.X + 1) mod Board_Width;
  end Move_Right;

  procedure Move_Left(Position : in out Position_Type) is
  begin
    Position.X :=
      (Position.X + Board_Width - 1) mod Board_Width;
  end Move_Left;

  -- Traces

  type Trace_Type is record
    Time_Stamp : Duration;
    Id         : Integer;
    Position   : Position_Type;
    Symbol     : Character;
  end record;

  type Trace_Array_Type is array
    (0 .. Nr_Of_Travelers * (Max_Steps + 1) + 2)
    of Trace_Type;

  type Traces_Sequence_Type is record
    Last        : Integer := -1;
    Trace_Array : Trace_Array_Type;
  end record;

  procedure Print_Trace(Trace : Trace_Type) is
  begin
    Put_Line(
      Duration'Image(Trace.Time_Stamp) & " " &
      Integer'Image(Trace.Id) & " " &
      Integer'Image(Trace.Position.X) & " " &
      Integer'Image(Trace.Position.Y) & " " &
      (' ', Trace.Symbol)
    );
  end Print_Trace;

  procedure Print_Traces(Traces : Traces_Sequence_Type) is
  begin
    for I in 0 .. Traces.Last loop
      Print_Trace(Traces.Trace_Array(I));
    end loop;
  end Print_Traces;

  -- Printer

  task Printer is
    entry Report(Traces : Traces_Sequence_Type);
    entry Stop;
  end Printer;

  task body Printer is
  begin
    loop
      select
        accept Report(Traces : Traces_Sequence_Type) do
          Print_Traces(Traces);
        end Report;
      or
        accept Stop;
        exit;
      end select;
    end loop;
  end Printer;

  -- Wild locators

  type Wild_Locator_Type is record
    Id      : Integer;
    Symbol  : Character;
    Expires : Time;
    Traces  : Traces_Sequence_Type;
  end record;

  -- Board cells

  type Cell_State is (
    Free,
    Occupied,
    Wild,
    Trapped_Wild
  );

  type Enter_Result is (
    Entered,
    Rejected,
    Trapped
  );

  task type Cell_Type is

    entry Init(
      P        : Position_Type;
      Seed     : Integer;
      Spawn_Id : Integer;
      Trap_Id  : Integer
    );

    entry Enter(
      From    : Position_Type;
      Initial : Boolean;
      Result  : out Enter_Result
    );

    entry Receive_Wild(
      Locator : Wild_Locator_Type;
      Success : out Boolean
    );

    entry Leave;

    entry Finish;
    entry Await_Quiet;
    entry Stop;

  end Cell_Type;

  type Board_Type is array
    (0 .. Board_Width - 1, 0 .. Board_Height - 1)
    of Cell_Type;

  Board : Board_Type;

  task body Cell_Type is

    G : Generator;

    Position : Position_Type;
    State    : Cell_State := Free;

    -- Wild locator currently occupying this cell.

    Wild_Locator : Wild_Locator_Type;

    -- Locator scheduled to spawn on this cell.

    Pending_Wild_Id : Integer := -1;
    Spawn_Time      : Time;
    Next_Check      : Time;

    -- Trap information.

    Is_Trap      : Boolean := False;
    Trap_Id      : Integer := -1;
    Trap_Traces  : Traces_Sequence_Type;
    Trap_Release : Time;

    -- Disable spawning after travelers finish.

    Finishing : Boolean := False;

    -- Store a trace of this trap.

    procedure Store_Trap_Trace(
      Initial : Boolean := False
    ) is
      Time_Stamp : Duration;
    begin

      if Initial then
        Time_Stamp := 0.0;
      else
        Time_Stamp := To_Duration(Clock - Start_Time);
      end if;

      Trap_Traces.Last := Trap_Traces.Last + 1;

      Trap_Traces.Trace_Array(Trap_Traces.Last) := (
        Time_Stamp => Time_Stamp,
        Id         => Trap_Id,
        Position   => Position,
        Symbol     => '#'
      );

    end Store_Trap_Trace;

    -- Store a trace of the wild locator.

    procedure Store_Wild_Trace(
      Disappearing : Boolean := False
    ) is
      Symbol : Character := Wild_Locator.Symbol;
    begin

      if Disappearing then
        Symbol := '.';
      end if;

      Wild_Locator.Traces.Last :=
        Wild_Locator.Traces.Last + 1;

      Wild_Locator.Traces.Trace_Array(
        Wild_Locator.Traces.Last
      ) := (
        Time_Stamp => To_Duration(Clock - Start_Time),
        Id         => Wild_Locator.Id,
        Position   => Position,
        Symbol     => Symbol
      );

    end Store_Wild_Trace;

    -- Create a wild locator on this cell.

    procedure Spawn_Wild is
    begin

      Wild_Locator.Id :=
        Nr_Of_Travelers + Pending_Wild_Id;

      Wild_Locator.Symbol :=
        Character'Val(
          Character'Pos('0') + Pending_Wild_Id
        );

      Wild_Locator.Expires :=
        Clock + To_Time_Span(
          Min_Wild_Lifetime +
          (Max_Wild_Lifetime - Min_Wild_Lifetime) *
          Duration(Random(G))
        );

      Wild_Locator.Traces.Last := -1;

      Pending_Wild_Id := -1;
      State := Wild;

      Store_Wild_Trace;

    end Spawn_Wild;

    -- Remove a wild locator and report its traces.

    procedure Remove_Wild is
    begin

      Store_Wild_Trace(True);

      Printer.Report(Wild_Locator.Traces);

      State := Free;

      -- The trap becomes visible again.

      if Is_Trap then
        Store_Trap_Trace;
      end if;

    end Remove_Wild;

    -- Check whether a wild locator has expired
    -- or has finished sleeping in a trap.

    procedure Expire_Wild is
    begin

      case State is

        when Wild =>
          if Clock >= Wild_Locator.Expires then
            Remove_Wild;
          end if;

        when Trapped_Wild =>
          if Clock >= Trap_Release then
            Remove_Wild;
          end if;

        when others =>
          null;

      end case;

    end Expire_Wild;

    -- Check whether a locator should appear or disappear.

    procedure Check_Wild is
    begin

      Expire_Wild;

      if not Finishing
        and then not Is_Trap
        and then State = Free
        and then Pending_Wild_Id >= 0
        and then Clock >= Spawn_Time
      then
        Spawn_Wild;
      end if;

    end Check_Wild;

    -- Attempt to relocate a wild locator.

    function Relocate_Wild(
      From : Position_Type
    ) return Boolean is

      Next_Position : Position_Type;
      Success : Boolean;

    begin

      for Direction in 0 .. 3 loop

        Next_Position := Position;

        case Direction is
          when 0 =>
            Move_Up(Next_Position);
          when 1 =>
            Move_Down(Next_Position);
          when 2 =>
            Move_Left(Next_Position);
          when 3 =>
            Move_Right(Next_Position);
        end case;

        -- Exclude the traveler's current position.

        if Next_Position /= From then

          Success := False;

          -- Conditional entry call prevents deadlocks.

          select
            Board(
              Next_Position.X,
              Next_Position.Y
            ).Receive_Wild(Wild_Locator, Success);
          else
            null;
          end select;

          if Success then
            State := Free;
            return True;
          end if;

        end if;

      end loop;

      return False;

    end Relocate_Wild;

  begin

    accept Init(
      P        : Position_Type;
      Seed     : Integer;
      Spawn_Id : Integer;
      Trap_Id  : Integer
    ) do

      Position := P;
      Reset(G, Seed);

      Pending_Wild_Id := Spawn_Id;

      Spawn_Time :=
        Clock + To_Time_Span(
          Max_Spawn_Delay * Duration(Random(G))
        );

      Is_Trap := Trap_Id >= 0;

      if Is_Trap then

        Cell_Type.Trap_Id :=
          Nr_Of_Travelers +
          Max_Wild_Locators +
          Trap_Id;

        -- Store the initial trap trace before
        -- any traveler starts moving.

        Store_Trap_Trace(True);

      end if;

    end Init;

    Next_Check := Clock + To_Time_Span(Cell_Check_Delay);

    loop

      if Clock >= Next_Check then
        Check_Wild;

        Next_Check :=
          Clock + To_Time_Span(Cell_Check_Delay);
      end if;

      select

        -- Travelers wait if the cell is occupied
        -- by another traveler.

        when State /= Occupied =>

          accept Enter(
            From    : Position_Type;
            Initial : Boolean;
            Result  : out Enter_Result
          ) do

            Result := Rejected;

            Expire_Wild;

            case State is

              when Free =>

                if Is_Trap then

                  -- Travelers cannot start on traps.

                  if not Initial then
                    State := Occupied;
                    Result := Trapped;
                  end if;

                else

                  State := Occupied;
                  Result := Entered;

                end if;

              when Wild =>

                if not Initial
                  and then Relocate_Wild(From)
                then
                  State := Occupied;
                  Result := Entered;
                end if;

              when Trapped_Wild =>

                -- A trapped wild locator cannot move.

                null;

              when Occupied =>
                null;

            end case;

          end Enter;

      or

        -- Receive a wild locator from another cell.

        accept Receive_Wild(
          Locator : Wild_Locator_Type;
          Success : out Boolean
        ) do

          Expire_Wild;

          Success := State = Free;

          if Success then

            Wild_Locator := Locator;

            if Is_Trap then

              -- The wild locator has entered a trap.

              State := Trapped_Wild;
              Wild_Locator.Symbol := '!';

              Trap_Release :=
                Clock + To_Time_Span(Trap_Delay);

            else

              State := Wild;

            end if;

            Store_Wild_Trace;

          end if;

        end Receive_Wild;

      or

        -- Release a cell occupied by a traveler.

        accept Leave do

          State := Free;

          -- A traveler killed by a trap has left.
          -- Make the trap visible again.

          if Is_Trap then
            Store_Trap_Trace;
          end if;

        end Leave;

      or

        -- Stop creating new wild locators.

        accept Finish do
          Finishing := True;
          Pending_Wild_Id := -1;
        end Finish;

      or

        -- Wait until the remaining wild locator
        -- has disappeared naturally.

        when Finishing
          and then State /= Wild
          and then State /= Trapped_Wild =>

          accept Await_Quiet;

      or

        -- Report trap traces and terminate.

        accept Stop do

          if Is_Trap then
            Printer.Report(Trap_Traces);
          end if;

        end Stop;

        exit;

      or

        delay until Next_Check;

      end select;

    end loop;

  end Cell_Type;

  -- Travelers

  type Traveler_Type is record
    Id       : Integer;
    Symbol   : Character;
    Position : Position_Type;
  end record;

  type Step_Result is (
    Moved,
    Blocked,
    Dead,
    Caught
  );

  task type Traveler_Task_Type is

    entry Init(Id : Integer; Seed : Integer; Symbol : Character);
    entry Start;
    entry Done;

  end Traveler_Task_Type;

  task body Traveler_Task_Type is

    G : Generator;
    Traveler : Traveler_Type;
    Time_Stamp : Duration;
    Nr_Of_Steps : Integer;
    Traces : Traces_Sequence_Type;

    procedure Store_Trace is
    begin

      Traces.Last := Traces.Last + 1;

      Traces.Trace_Array(Traces.Last) := (
        Time_Stamp => Time_Stamp,
        Id         => Traveler.Id,
        Position   => Traveler.Position,
        Symbol     => Traveler.Symbol
      );

    end Store_Trace;

    function Make_Step return Step_Result is

      N : Integer;
      Next_Position : Position_Type := Traveler.Position;
      Result : Enter_Result;

    begin

      N := Integer(Float'Floor(4.0 * Random(G)));

      case N is
        when 0 =>
          Move_Up(Next_Position);
        when 1 =>
          Move_Down(Next_Position);
        when 2 =>
          Move_Left(Next_Position);
        when 3 =>
          Move_Right(Next_Position);
        when others =>
          null;
      end case;

      -- Wait for the destination cell.
      -- If occupied for too long, die.

      select

        Board(
          Next_Position.X,
          Next_Position.Y
        ).Enter(
          Traveler.Position,
          False,
          Result
        );

      or

        delay Timeout;
        return Dead;

      end select;

      if Result = Rejected then
        return Blocked;
      end if;

      -- Destination is now reserved for this traveler.
      -- Release the previous cell.

      Board(
        Traveler.Position.X,
        Traveler.Position.Y
      ).Leave;

      Traveler.Position := Next_Position;

      -- Check whether the destination is a trap.

      if Result = Trapped then
        return Caught;
      end if;

      return Moved;

    end Make_Step;

  begin

    accept Init(
      Id     : Integer;
      Seed   : Integer;
      Symbol : Character
    ) do

      Reset(G, Seed);

      Traveler.Id := Id;
      Traveler.Symbol := Symbol;

      -- Find and occupy a free initial position.
      -- Trap cells reject initial placement.

      loop
        declare

          P : constant Position_Type := (
            X => Integer(Float'Floor(
              Float(Board_Width) * Random(G)
            )),
            Y => Integer(Float'Floor(
              Float(Board_Height) * Random(G)
            ))
          );

          Result : Enter_Result := Rejected;

        begin

          select
            Board(P.X, P.Y).Enter(P, True, Result);
          else
            null;
          end select;

          if Result = Entered then
            Traveler.Position := P;
            exit;
          end if;

        end;
      end loop;

      Time_Stamp := 0.0;
      Store_Trace;

      Nr_Of_Steps := Min_Steps +
        Integer(Float(Max_Steps - Min_Steps) * Random(G));

    end Init;

    -- Wait for initialization of remaining travelers.

    accept Start;

    for Step in 0 .. Nr_Of_Steps loop

      delay Min_Delay +
        (Max_Delay - Min_Delay) * Duration(Random(G));

      case Make_Step is

        when Moved =>

          Time_Stamp := To_Duration(Clock - Start_Time);
          Store_Trace;

        when Blocked =>

          -- Wild locator could not be relocated.

          null;

        when Dead =>

          -- Movement timeout.
          -- The traveler remains on its current cell.

          Traveler.Symbol := To_Lower(Traveler.Symbol);
          Time_Stamp := To_Duration(Clock - Start_Time);
          Store_Trace;

          exit;

        when Caught =>

          -- The traveler entered a trap.

          Traveler.Symbol := To_Lower(Traveler.Symbol);
          Time_Stamp := To_Duration(Clock - Start_Time);
          Store_Trace;

          -- Sleep while occupying the trap.

          delay Trap_Delay;

          -- Release the trap before terminating.

          Board(
            Traveler.Position.X,
            Traveler.Position.Y
          ).Leave;

          exit;

      end case;

    end loop;

    Printer.Report(Traces);

    accept Done;

  end Traveler_Task_Type;

  -- Local declarations for main task

  Travel_Tasks : array (0 .. Nr_Of_Travelers - 1)
    of Traveler_Task_Type;

  Symbol : Character := 'A';

  G : Generator;

  -- Initial locations of wild locators.
  -- Used exclusively by the main task.

  Spawn_Ids : array
    (0 .. Board_Width - 1, 0 .. Board_Height - 1)
    of Integer := (others => (others => -1));

  -- Initial locations of traps.
  -- Used exclusively by the main task.

  Trap_Ids : array
    (0 .. Board_Width - 1, 0 .. Board_Height - 1)
    of Integer := (others => (others => -1));

begin

  Reset(G);

  -- Print parameters needed by the display script.

  Put_Line(
    "-1 " &
    Integer'Image(
      Nr_Of_Travelers +
      Max_Wild_Locators +
      Nr_Of_Traps
    ) & " " &
    Integer'Image(Board_Width) & " " &
    Integer'Image(Board_Height)
  );

  -- Randomly select distinct trap cells.

  for I in 0 .. Nr_Of_Traps - 1 loop
    loop
      declare

        X : Integer := Integer(Float'Floor(
          Float(Board_Width) * Random(G)
        ));

        Y : Integer := Integer(Float'Floor(
          Float(Board_Height) * Random(G)
        ));

      begin

        if Trap_Ids(X, Y) = -1 then
          Trap_Ids(X, Y) := I;
          exit;
        end if;

      end;
    end loop;
  end loop;

  -- Randomly select a distinct spawning cell
  -- for each wild locator.
  -- Wild locators cannot spawn on traps.

  for I in 0 .. Max_Wild_Locators - 1 loop
    loop
      declare

        X : Integer := Integer(Float'Floor(
          Float(Board_Width) * Random(G)
        ));

        Y : Integer := Integer(Float'Floor(
          Float(Board_Height) * Random(G)
        ));

      begin

        if Spawn_Ids(X, Y) = -1
          and then Trap_Ids(X, Y) = -1
        then
          Spawn_Ids(X, Y) := I;
          exit;
        end if;

      end;
    end loop;
  end loop;

  -- Initialize board cells.
  -- Initial trap traces are stored here.

  for X in 0 .. Board_Width - 1 loop
    for Y in 0 .. Board_Height - 1 loop

      Board(X, Y).Init(
        (X => X, Y => Y),
        Cell_Seeds(X * Board_Height + Y + 1),
        Spawn_Ids(X, Y),
        Trap_Ids(X, Y)
      );

    end loop;
  end loop;

  -- Initialize travelers.

  for I in Travel_Tasks'Range loop
    Travel_Tasks(I).Init(I, Seeds(I + 1), Symbol);
    Symbol := Character'Succ(Symbol);
  end loop;

  -- Start travelers.

  for I in Travel_Tasks'Range loop
    Travel_Tasks(I).Start;
  end loop;

  -- Wait for all travelers to finish.

  for I in Travel_Tasks'Range loop
    Travel_Tasks(I).Done;
  end loop;

  -- Prevent new wild locators from spawning.

  for X in 0 .. Board_Width - 1 loop
    for Y in 0 .. Board_Height - 1 loop
      Board(X, Y).Finish;
    end loop;
  end loop;

  -- Wait for all remaining wild locators to die.

  for X in 0 .. Board_Width - 1 loop
    for Y in 0 .. Board_Height - 1 loop
      Board(X, Y).Await_Quiet;
    end loop;
  end loop;

  -- Stop board cells and report trap traces.
  -- All travelers and wild locators have now finished.

  for X in 0 .. Board_Width - 1 loop
    for Y in 0 .. Board_Height - 1 loop
      Board(X, Y).Stop;
    end loop;
  end loop;

  -- Stop printer.

  Printer.Stop;

end Travelers;

unit Mike5.Storage.SQLite;

interface

uses
  System.Generics.Collections,
  System.SysUtils,
  FireDAC.Comp.Client,
  Mike5.Model;

type
  TWorkoutStore = class
  private
    FConnection: TFDConnection;
    FDatabaseFile: string;
    procedure ExecSQL(const SQL: string);
    function NewQuery: TFDQuery;
    function ColumnExists(const TableName, ColumnName: string): Boolean;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Open;
    procedure EnsureSchema;
    function LoadProfiles: TObjectList<TIntervalProfile>;
    function LoadExercises: TObjectList<TExercise>;
    function LoadWeeks: TObjectList<TTrainingWeek>;
    function LoadWeekDays(const WeekID: Integer): TObjectList<TTrainingDay>;
    procedure SaveProfile(const Profile: TIntervalProfile);
    procedure SaveExercise(const Exercise: TExercise);
    procedure SaveWeek(const Week: TTrainingWeek);
    procedure SaveTrainingDay(const Day: TTrainingDay);
    procedure DeleteProfile(const ProfileID: Integer);
    procedure DeleteExercise(const ExerciseID: Integer);
    procedure SeedDefaultsIfEmpty;

    property DatabaseFile: string read FDatabaseFile;
  end;

implementation

uses
  System.IOUtils,
  FireDAC.DApt,
  FireDAC.FMXUI.Wait,
  FireDAC.Stan.Async,
  FireDAC.Stan.Def,
  FireDAC.Stan.Error,
  FireDAC.Stan.Intf,
  FireDAC.Stan.Param,
  FireDAC.Phys,
  FireDAC.Phys.SQLite,
  FireDAC.Phys.SQLiteDef;

constructor TWorkoutStore.Create;
var
  DataDir: string;
begin
  inherited Create;
  DataDir := TPath.Combine(TPath.GetDocumentsPath, 'Mike5IntervalTrainer');
  TDirectory.CreateDirectory(DataDir);
  FDatabaseFile := TPath.Combine(DataDir, 'workouts.sqlite');

  FConnection := TFDConnection.Create(nil);
  FConnection.LoginPrompt := False;
  FConnection.DriverName := 'SQLite';
  FConnection.Params.Values['Database'] := FDatabaseFile;
  FConnection.Params.Values['LockingMode'] := 'Normal';
end;

function TWorkoutStore.ColumnExists(const TableName, ColumnName: string): Boolean;
var
  Query: TFDQuery;
begin
  Result := False;
  Query := NewQuery;
  try
    Query.SQL.Text := Format('pragma table_info(%s)', [TableName]);
    Query.Open;
    while not Query.Eof do
    begin
      if SameText(Query.FieldByName('name').AsString, ColumnName) then
        Exit(True);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

destructor TWorkoutStore.Destroy;
begin
  FConnection.Free;
  inherited;
end;

procedure TWorkoutStore.DeleteProfile(const ProfileID: Integer);
var
  Query: TFDQuery;
begin
  Query := NewQuery;
  try
    Query.SQL.Text := 'delete from interval_profiles where id = :id';
    Query.ParamByName('id').AsInteger := ProfileID;
    Query.ExecSQL;
  finally
    Query.Free;
  end;
end;

procedure TWorkoutStore.DeleteExercise(const ExerciseID: Integer);
var
  Query: TFDQuery;
begin
  Query := NewQuery;
  try
    Query.SQL.Text := 'delete from exercises where id = :id';
    Query.ParamByName('id').AsInteger := ExerciseID;
    Query.ExecSQL;
  finally
    Query.Free;
  end;
end;

procedure TWorkoutStore.EnsureSchema;
begin
  ExecSQL(
    'create table if not exists exercises (' +
    'id integer primary key autoincrement,' +
    'exercise_number integer not null default 0,' +
    'title text not null,' +
    'category text not null,' +
    'primary_muscle text,' +
    'secondary_muscle text,' +
    'needs_cable_pulley integer not null default 0,' +
    'needs_blocker integer not null default 0,' +
    'default_sled_height_cm real not null default 0,' +
    'page_url text,' +
    'image_url text,' +
    'notes text,' +
    'updated_at text not null default current_timestamp)');

  ExecSQL(
    'create table if not exists interval_profiles (' +
    'id integer primary key autoincrement,' +
    'name text not null,' +
    'exercise_id integer not null default 0,' +
    'exercise_name text not null,' +
    'category text not null,' +
    'work_seconds integer not null,' +
    'rest_seconds integer not null,' +
    'set_count integer not null,' +
    'min_set_count integer not null default 4,' +
    'duration_weeks integer not null default 5,' +
    'base_weeks integer not null default 3,' +
    'progression_weeks integer not null default 2,' +
    'sled_height_cm real not null,' +
    'difficulty integer not null,' +
    'notes text,' +
    'updated_at text not null default current_timestamp)');

  ExecSQL(
    'create table if not exists training_weeks (' +
    'id integer primary key autoincrement,' +
    'interval_profile_id integer not null default 0,' +
    'name text not null,' +
    'sort_order integer not null default 0,' +
    'updated_at text not null default current_timestamp)');

  ExecSQL(
    'create table if not exists training_days (' +
    'id integer primary key autoincrement,' +
    'week_id integer not null,' +
    'day_index integer not null,' +
    'muscle_group text,' +
    'exercise_id integer not null default 0,' +
    'interval_profile_id integer not null default 0,' +
    'is_rest_day integer not null default 0,' +
    'updated_at text not null default current_timestamp)');

  if not ColumnExists('interval_profiles', 'exercise_id') then
    ExecSQL('alter table interval_profiles add column exercise_id integer not null default 0');
  if not ColumnExists('interval_profiles', 'min_set_count') then
    ExecSQL('alter table interval_profiles add column min_set_count integer not null default 4');
  if not ColumnExists('interval_profiles', 'duration_weeks') then
    ExecSQL('alter table interval_profiles add column duration_weeks integer not null default 5');
  if not ColumnExists('interval_profiles', 'base_weeks') then
    ExecSQL('alter table interval_profiles add column base_weeks integer not null default 3');
  if not ColumnExists('interval_profiles', 'progression_weeks') then
    ExecSQL('alter table interval_profiles add column progression_weeks integer not null default 2');
  if not ColumnExists('training_weeks', 'interval_profile_id') then
    ExecSQL('alter table training_weeks add column interval_profile_id integer not null default 0');
  if not ColumnExists('training_days', 'interval_profile_id') then
    ExecSQL('alter table training_days add column interval_profile_id integer not null default 0');
  if not ColumnExists('exercises', 'page_url') then
    ExecSQL('alter table exercises add column page_url text');
  if not ColumnExists('exercises', 'image_url') then
    ExecSQL('alter table exercises add column image_url text');
end;

procedure TWorkoutStore.ExecSQL(const SQL: string);
var
  Query: TFDQuery;
begin
  Query := NewQuery;
  try
    Query.SQL.Text := SQL;
    Query.ExecSQL;
  finally
    Query.Free;
  end;
end;

function TWorkoutStore.LoadExercises: TObjectList<TExercise>;
var
  Query: TFDQuery;
  Exercise: TExercise;
begin
  Result := TObjectList<TExercise>.Create(True);
  Query := NewQuery;
  try
    Query.SQL.Text :=
      'select id, exercise_number, title, category, primary_muscle, secondary_muscle, ' +
      'needs_cable_pulley, needs_blocker, default_sled_height_cm, page_url, image_url, notes ' +
      'from exercises order by exercise_number, title';
    Query.Open;
    while not Query.Eof do
    begin
      Exercise := TExercise.Create;
      Exercise.ID := Query.FieldByName('id').AsInteger;
      Exercise.ExerciseNumber := Query.FieldByName('exercise_number').AsInteger;
      Exercise.Title := Query.FieldByName('title').AsString;
      Exercise.Category := Query.FieldByName('category').AsString;
      Exercise.PrimaryMuscle := Query.FieldByName('primary_muscle').AsString;
      Exercise.SecondaryMuscle := Query.FieldByName('secondary_muscle').AsString;
      Exercise.NeedsCablePulley := Query.FieldByName('needs_cable_pulley').AsInteger <> 0;
      Exercise.NeedsBlocker := Query.FieldByName('needs_blocker').AsInteger <> 0;
      Exercise.DefaultSledHeightCm := Query.FieldByName('default_sled_height_cm').AsFloat;
      Exercise.PageUrl := Query.FieldByName('page_url').AsString;
      Exercise.ImageUrl := Query.FieldByName('image_url').AsString;
      Exercise.Notes := Query.FieldByName('notes').AsString;
      Result.Add(Exercise);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

function TWorkoutStore.LoadWeekDays(const WeekID: Integer): TObjectList<TTrainingDay>;
var
  Query: TFDQuery;
  Day: TTrainingDay;
begin
  Result := TObjectList<TTrainingDay>.Create(True);
  Query := NewQuery;
  try
    Query.SQL.Text :=
      'select id, week_id, day_index, muscle_group, exercise_id, interval_profile_id, is_rest_day ' +
      'from training_days where week_id = :week_id order by day_index';
    Query.ParamByName('week_id').AsInteger := WeekID;
    Query.Open;
    while not Query.Eof do
    begin
      Day := TTrainingDay.Create;
      Day.ID := Query.FieldByName('id').AsInteger;
      Day.WeekID := Query.FieldByName('week_id').AsInteger;
      Day.DayIndex := Query.FieldByName('day_index').AsInteger;
      Day.MuscleGroup := Query.FieldByName('muscle_group').AsString;
      Day.ExerciseID := Query.FieldByName('exercise_id').AsInteger;
      Day.IntervalProfileID := Query.FieldByName('interval_profile_id').AsInteger;
      Day.IsRestDay := Query.FieldByName('is_rest_day').AsInteger <> 0;
      Result.Add(Day);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

function TWorkoutStore.LoadWeeks: TObjectList<TTrainingWeek>;
var
  Query: TFDQuery;
  Week: TTrainingWeek;
begin
  Result := TObjectList<TTrainingWeek>.Create(True);
  Query := NewQuery;
  try
    Query.SQL.Text := 'select id, interval_profile_id, name, sort_order from training_weeks order by sort_order, id';
    Query.Open;
    while not Query.Eof do
    begin
      Week := TTrainingWeek.Create;
      Week.ID := Query.FieldByName('id').AsInteger;
      Week.IntervalProfileID := Query.FieldByName('interval_profile_id').AsInteger;
      Week.Name := Query.FieldByName('name').AsString;
      Week.SortOrder := Query.FieldByName('sort_order').AsInteger;
      Result.Add(Week);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

function TWorkoutStore.LoadProfiles: TObjectList<TIntervalProfile>;
var
  Query: TFDQuery;
  Profile: TIntervalProfile;
begin
  Result := TObjectList<TIntervalProfile>.Create(True);
  Query := NewQuery;
  try
    Query.SQL.Text :=
      'select id, name, exercise_name, category, work_seconds, rest_seconds, ' +
      'exercise_id, set_count, min_set_count, duration_weeks, base_weeks, progression_weeks, sled_height_cm, difficulty, notes ' +
      'from interval_profiles order by id';
    Query.Open;
    while not Query.Eof do
    begin
      Profile := TIntervalProfile.Create;
      Profile.ID := Query.FieldByName('id').AsInteger;
      Profile.Name := Query.FieldByName('name').AsString;
      Profile.ExerciseID := Query.FieldByName('exercise_id').AsInteger;
      Profile.ExerciseName := Query.FieldByName('exercise_name').AsString;
      Profile.Category := Query.FieldByName('category').AsString;
      Profile.WorkSeconds := Query.FieldByName('work_seconds').AsInteger;
      Profile.RestSeconds := Query.FieldByName('rest_seconds').AsInteger;
      Profile.SetCount := Query.FieldByName('set_count').AsInteger;
      Profile.MinSetCount := Query.FieldByName('min_set_count').AsInteger;
      Profile.DurationWeeks := Query.FieldByName('duration_weeks').AsInteger;
      Profile.BaseWeeks := Query.FieldByName('base_weeks').AsInteger;
      Profile.ProgressionWeeks := Query.FieldByName('progression_weeks').AsInteger;
      Profile.SledHeightCm := Query.FieldByName('sled_height_cm').AsFloat;
      Profile.Difficulty := Query.FieldByName('difficulty').AsInteger;
      Profile.Notes := Query.FieldByName('notes').AsString;
      Result.Add(Profile);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

procedure TWorkoutStore.SaveExercise(const Exercise: TExercise);
var
  Query: TFDQuery;
begin
  Query := NewQuery;
  try
    if Exercise.ID = 0 then
    begin
      Query.SQL.Text :=
        'insert into exercises ' +
        '(exercise_number, title, category, primary_muscle, secondary_muscle, needs_cable_pulley, needs_blocker, default_sled_height_cm, page_url, image_url, notes, updated_at) ' +
        'values (:exercise_number, :title, :category, :primary_muscle, :secondary_muscle, :needs_cable_pulley, :needs_blocker, :default_sled_height_cm, :page_url, :image_url, :notes, current_timestamp)';
    end
    else
    begin
      Query.SQL.Text :=
        'update exercises set exercise_number = :exercise_number, title = :title, category = :category, ' +
        'primary_muscle = :primary_muscle, secondary_muscle = :secondary_muscle, ' +
        'needs_cable_pulley = :needs_cable_pulley, needs_blocker = :needs_blocker, ' +
        'default_sled_height_cm = :default_sled_height_cm, page_url = :page_url, image_url = :image_url, notes = :notes, updated_at = current_timestamp ' +
        'where id = :id';
      Query.ParamByName('id').AsInteger := Exercise.ID;
    end;

    Query.ParamByName('exercise_number').AsInteger := Exercise.ExerciseNumber;
    Query.ParamByName('title').AsString := Exercise.Title;
    Query.ParamByName('category').AsString := Exercise.Category;
    Query.ParamByName('primary_muscle').AsString := Exercise.PrimaryMuscle;
    Query.ParamByName('secondary_muscle').AsString := Exercise.SecondaryMuscle;
    Query.ParamByName('needs_cable_pulley').AsInteger := Ord(Exercise.NeedsCablePulley);
    Query.ParamByName('needs_blocker').AsInteger := Ord(Exercise.NeedsBlocker);
    Query.ParamByName('default_sled_height_cm').AsFloat := Exercise.DefaultSledHeightCm;
    Query.ParamByName('page_url').AsString := Exercise.PageUrl;
    Query.ParamByName('image_url').AsString := Exercise.ImageUrl;
    Query.ParamByName('notes').AsString := Exercise.Notes;
    Query.ExecSQL;

    if Exercise.ID = 0 then
    begin
      Query.Close;
      Query.SQL.Text := 'select last_insert_rowid() as id';
      Query.Open;
      Exercise.ID := Query.FieldByName('id').AsInteger;
    end;
  finally
    Query.Free;
  end;
end;

function TWorkoutStore.NewQuery: TFDQuery;
begin
  Result := TFDQuery.Create(nil);
  Result.Connection := FConnection;
end;

procedure TWorkoutStore.Open;
begin
  FConnection.Connected := True;
end;

procedure TWorkoutStore.SaveProfile(const Profile: TIntervalProfile);
var
  Query: TFDQuery;
begin
  Query := NewQuery;
  try
    if Profile.ID = 0 then
    begin
      Query.SQL.Text :=
        'insert into interval_profiles ' +
        '(name, exercise_id, exercise_name, category, work_seconds, rest_seconds, set_count, min_set_count, duration_weeks, base_weeks, progression_weeks, sled_height_cm, difficulty, notes, updated_at) ' +
        'values (:name, :exercise_id, :exercise_name, :category, :work_seconds, :rest_seconds, :set_count, :min_set_count, :duration_weeks, :base_weeks, :progression_weeks, :sled_height_cm, :difficulty, :notes, current_timestamp)';
    end
    else
    begin
      Query.SQL.Text :=
        'update interval_profiles set ' +
        'name = :name, exercise_id = :exercise_id, exercise_name = :exercise_name, category = :category, ' +
        'work_seconds = :work_seconds, rest_seconds = :rest_seconds, set_count = :set_count, min_set_count = :min_set_count, ' +
        'duration_weeks = :duration_weeks, base_weeks = :base_weeks, progression_weeks = :progression_weeks, ' +
        'sled_height_cm = :sled_height_cm, difficulty = :difficulty, notes = :notes, updated_at = current_timestamp ' +
        'where id = :id';
      Query.ParamByName('id').AsInteger := Profile.ID;
    end;

    Query.ParamByName('name').AsString := Profile.Name;
    Query.ParamByName('exercise_id').AsInteger := Profile.ExerciseID;
    Query.ParamByName('exercise_name').AsString := Profile.ExerciseName;
    Query.ParamByName('category').AsString := Profile.Category;
    Query.ParamByName('work_seconds').AsInteger := Profile.WorkSeconds;
    Query.ParamByName('rest_seconds').AsInteger := Profile.RestSeconds;
    Query.ParamByName('set_count').AsInteger := Profile.SetCount;
    Query.ParamByName('min_set_count').AsInteger := Profile.MinSetCount;
    Query.ParamByName('duration_weeks').AsInteger := Profile.DurationWeeks;
    Query.ParamByName('base_weeks').AsInteger := Profile.BaseWeeks;
    Query.ParamByName('progression_weeks').AsInteger := Profile.ProgressionWeeks;
    Query.ParamByName('sled_height_cm').AsFloat := Profile.SledHeightCm;
    Query.ParamByName('difficulty').AsInteger := Profile.Difficulty;
    Query.ParamByName('notes').AsString := Profile.Notes;
    Query.ExecSQL;

    if Profile.ID = 0 then
    begin
      Query.Close;
      Query.SQL.Text := 'select last_insert_rowid() as id';
      Query.Open;
      Profile.ID := Query.FieldByName('id').AsInteger;
    end;
  finally
    Query.Free;
  end;
end;

procedure TWorkoutStore.SaveTrainingDay(const Day: TTrainingDay);
var
  Query: TFDQuery;
begin
  Query := NewQuery;
  try
    if Day.ID = 0 then
      Query.SQL.Text :=
        'insert into training_days (week_id, day_index, muscle_group, exercise_id, interval_profile_id, is_rest_day, updated_at) ' +
        'values (:week_id, :day_index, :muscle_group, :exercise_id, :interval_profile_id, :is_rest_day, current_timestamp)'
    else
    begin
      Query.SQL.Text :=
        'update training_days set week_id = :week_id, day_index = :day_index, muscle_group = :muscle_group, ' +
        'exercise_id = :exercise_id, interval_profile_id = :interval_profile_id, is_rest_day = :is_rest_day, updated_at = current_timestamp ' +
        'where id = :id';
      Query.ParamByName('id').AsInteger := Day.ID;
    end;

    Query.ParamByName('week_id').AsInteger := Day.WeekID;
    Query.ParamByName('day_index').AsInteger := Day.DayIndex;
    Query.ParamByName('muscle_group').AsString := Day.MuscleGroup;
    Query.ParamByName('exercise_id').AsInteger := Day.ExerciseID;
    Query.ParamByName('interval_profile_id').AsInteger := Day.IntervalProfileID;
    Query.ParamByName('is_rest_day').AsInteger := Ord(Day.IsRestDay);
    Query.ExecSQL;

    if Day.ID = 0 then
    begin
      Query.Close;
      Query.SQL.Text := 'select last_insert_rowid() as id';
      Query.Open;
      Day.ID := Query.FieldByName('id').AsInteger;
    end;
  finally
    Query.Free;
  end;
end;

procedure TWorkoutStore.SaveWeek(const Week: TTrainingWeek);
var
  Query: TFDQuery;
begin
  Query := NewQuery;
  try
    if Week.ID = 0 then
      Query.SQL.Text :=
        'insert into training_weeks (interval_profile_id, name, sort_order, updated_at) values (:interval_profile_id, :name, :sort_order, current_timestamp)'
    else
    begin
      Query.SQL.Text :=
        'update training_weeks set interval_profile_id = :interval_profile_id, name = :name, sort_order = :sort_order, updated_at = current_timestamp where id = :id';
      Query.ParamByName('id').AsInteger := Week.ID;
    end;

    Query.ParamByName('interval_profile_id').AsInteger := Week.IntervalProfileID;
    Query.ParamByName('name').AsString := Week.Name;
    Query.ParamByName('sort_order').AsInteger := Week.SortOrder;
    Query.ExecSQL;

    if Week.ID = 0 then
    begin
      Query.Close;
      Query.SQL.Text := 'select last_insert_rowid() as id';
      Query.Open;
      Week.ID := Query.FieldByName('id').AsInteger;
    end;
  finally
    Query.Free;
  end;
end;

procedure TWorkoutStore.SeedDefaultsIfEmpty;
var
  Query: TFDQuery;
  Profile: TIntervalProfile;
  Exercise: TExercise;
  Week: TTrainingWeek;
  Day: TTrainingDay;
  FirstExerciseID: Integer;
  HasProfiles: Boolean;
  Big5ProfileID: Integer;

  function HasText(const Text, Token: string): Boolean;
  begin
    Result := Pos(LowerCase(Token), LowerCase(Text)) > 0;
  end;

  function ExtractNumber(const Slug: string): Integer;
  begin
    Result := 0;
    if (Length(Slug) >= 4) and
      (Slug[1] >= '0') and (Slug[1] <= '9') and
      (Slug[2] >= '0') and (Slug[2] <= '9') and
      (Slug[3] >= '0') and (Slug[3] <= '9') and
      (Slug[4] = '-') then
      Result := StrToIntDef(Copy(Slug, 1, 3), 0);
  end;

  function TitleFromSlug(const Slug: string): string;
  var
    I: Integer;
    Source: string;
    MakeUpper: Boolean;
  begin
    Source := Slug;
    if ExtractNumber(Source) > 0 then
      Delete(Source, 1, 4);
    Result := StringReplace(Source, '-', ' ', [rfReplaceAll]);
    MakeUpper := True;
    for I := 1 to Length(Result) do
    begin
      if MakeUpper and (Result[I] >= 'a') and (Result[I] <= 'z') then
      begin
        Result[I] := UpCase(Result[I]);
        MakeUpper := False;
      end
      else
        MakeUpper := Result[I] = ' ';
    end;
  end;

  function GuessPrimaryMuscle(const Text: string): string;
  begin
    if HasText(Text, 'trizeps') or HasText(Text, 'dips') then
      Result := 'Trizeps'
    else if HasText(Text, 'bizeps') or HasText(Text, 'curl') then
      Result := 'Bizeps'
    else if HasText(Text, 'schulter') or HasText(Text, 'facepull') or
      HasText(Text, 'rotation') or HasText(Text, 'seitenheben') then
      Result := 'Schulter'
    else if HasText(Text, 'latzug') or HasText(Text, 'klimmzug') or
      HasText(Text, 'rudern') or HasText(Text, 'ruderzug') then
      Result := 'Ruecken'
    else if HasText(Text, 'kniebeuge') or HasText(Text, 'beinpresse') or
      HasText(Text, 'ausfallschritte') or HasText(Text, 'kreuzheben') or
      HasText(Text, 'wadenheben') or HasText(Text, 'beinbeuger') or
      HasText(Text, 'beinstrecker') or HasText(Text, 'adduktion') or
      HasText(Text, 'abduktion') then
      Result := 'Beine'
    else if HasText(Text, 'crunch') or HasText(Text, 'plank') or
      HasText(Text, 'rumpf') or HasText(Text, 'twist') or
      HasText(Text, 'beinheben') or HasText(Text, 'mountain') or
      HasText(Text, 'hueft') or HasText(Text, 'becken') then
      Result := 'Core'
    else if HasText(Text, 'bank') or HasText(Text, 'brust') or
      HasText(Text, 'butterfly') or HasText(Text, 'flys') or
      HasText(Text, 'liegestuetze') then
      Result := 'Brust'
    else if HasText(Text, 'unterarm') then
      Result := 'Unterarm'
    else
      Result := 'Ganzkoerper';
  end;

  function GuessCategory(const Muscle: string): string;
  begin
    if SameText(Muscle, 'Core') then
      Result := 'CORE'
    else if SameText(Muscle, 'Brust') or SameText(Muscle, 'Ruecken') or
      SameText(Muscle, 'Beine') or SameText(Muscle, 'Schulter') then
      Result := 'BIG5'
    else
      Result := 'ASSISTANCE';
  end;

  function GuessSledHeight(const Muscle: string): Double;
  begin
    if SameText(Muscle, 'Beine') then
      Result := 28
    else if SameText(Muscle, 'Brust') then
      Result := 23
    else if SameText(Muscle, 'Ruecken') then
      Result := 22
    else if SameText(Muscle, 'Schulter') then
      Result := 18
    else if SameText(Muscle, 'Core') then
      Result := 0
    else
      Result := 16;
  end;

  procedure AddExercise(const Number: Integer; const Title, Category, PrimaryMuscle,
    SecondaryMuscle: string; const SledHeight: Double; const CablePulley: Boolean = False;
    const Blocker: Boolean = False); forward;

  function FindExerciseIDByMuscle(const Muscle: string): Integer;
  var
    Lookup: TFDQuery;
  begin
    Result := FirstExerciseID;
    Lookup := NewQuery;
    try
      Lookup.SQL.Text :=
        'select id from exercises where lower(primary_muscle) = lower(:muscle) ' +
        'order by case when exercise_number > 0 then 0 else 1 end, exercise_number, title limit 1';
      Lookup.ParamByName('muscle').AsString := Muscle;
      Lookup.Open;
      if not Lookup.Eof then
        Result := Lookup.FieldByName('id').AsInteger;
    finally
      Lookup.Free;
    end;
  end;

  procedure SeedTrainingWeek(const WeekNo, IntervalProfileID: Integer);
  const
    Muscles: array[1..5] of string = ('Brust', 'Beine', 'Ruecken', 'Schulter', 'Core');
  var
    I: Integer;
  begin
      Week := TTrainingWeek.Create;
    try
      Week.Name := Format('Woche %d', [WeekNo]);
      Week.IntervalProfileID := IntervalProfileID;
      Week.SortOrder := WeekNo;
      SaveWeek(Week);

      Day := TTrainingDay.Create;
      try
        for I := 1 to 7 do
        begin
          Day.ID := 0;
          Day.WeekID := Week.ID;
          Day.DayIndex := I;
          Day.IntervalProfileID := IntervalProfileID;
          Day.IsRestDay := I > 5;
          if Day.IsRestDay then
          begin
            Day.MuscleGroup := 'Pause';
            Day.ExerciseID := 0;
          end
          else
          begin
            Day.MuscleGroup := Muscles[I];
            Day.ExerciseID := FindExerciseIDByMuscle(Day.MuscleGroup);
          end;
          SaveTrainingDay(Day);
        end;
      finally
        Day.Free;
      end;
    finally
      Week.Free;
    end;
  end;

  procedure AddExerciseSlug(const Slug: string);
  var
    Title: string;
    Muscle: string;
  begin
    Title := TitleFromSlug(Slug);
    Muscle := GuessPrimaryMuscle(Slug);
    AddExercise(ExtractNumber(Slug), Title, GuessCategory(Muscle), Muscle, '',
      GuessSledHeight(Muscle), HasText(Slug, 'seilzug'), HasText(Slug, 'blocker'));
    Exercise.PageUrl := 'https://eisenhorn.com/de-ch/training/kraftuebungen/' + Slug + '/';
    SaveExercise(Exercise);
  end;

  procedure AddExercise(const Number: Integer; const Title, Category, PrimaryMuscle,
    SecondaryMuscle: string; const SledHeight: Double; const CablePulley: Boolean = False;
    const Blocker: Boolean = False);
  begin
    Exercise.ID := 0;
    Exercise.ExerciseNumber := Number;
    Exercise.Title := Title;
    Exercise.Category := Category;
    Exercise.PrimaryMuscle := PrimaryMuscle;
    Exercise.SecondaryMuscle := SecondaryMuscle;
    Exercise.DefaultSledHeightCm := SledHeight;
    Exercise.NeedsCablePulley := CablePulley;
    Exercise.NeedsBlocker := Blocker;
    Exercise.Notes := '';
    SaveExercise(Exercise);
    if FirstExerciseID = 0 then
      FirstExerciseID := Exercise.ID;
  end;
begin
  FirstExerciseID := 0;
  Big5ProfileID := 0;

  Query := NewQuery;
  try
    Query.SQL.Text := 'select count(*) as exercise_count from exercises';
    Query.Open;
    if Query.FieldByName('exercise_count').AsInteger = 0 then
    begin
      Exercise := TExercise.Create;
      try
        AddExerciseSlug('011-trizepsuebung-mit-griffband-kniend');
        AddExerciseSlug('031-einbeinige-kniebeuge-am-horn');
        AddExerciseSlug('055-haengendes-beinheben-mit-angewinkelten-beinen');
        AddExerciseSlug('063-recrunch-mit-griffband');
        AddExerciseSlug('066-trizepsuebung-mit-griffstange-kniend');
        AddExerciseSlug('072-schulterdruecken-hinter-dem-kopf');
        AddExerciseSlug('073-dips-mit-griffband-tief');
        AddExerciseSlug('094-trizepsuebung-mit-griffstange-untergriff-kniend');
        AddExerciseSlug('110-schulterdruecken-mit-engem-griff-sitzend');
        AddExerciseSlug('111-latzug-in-den-nacken-sitzend');
        AddExerciseSlug('115-latzug-zur-brust-sitzend');
        AddExerciseSlug('200-schulterdruecken-vor-dem-kopf');
        AddExerciseSlug('201-vorgebeugtes-rudern-mit-griffstange');
        AddExerciseSlug('202-frontkniebeugen');
        AddExerciseSlug('203-kniebeugen');
        AddExerciseSlug('204-kreuzheben');
        AddExerciseSlug('205-rumaenisches-kreuzheben');
        AddExerciseSlug('206-latzug-mit-griff-am-horn');
        AddExerciseSlug('207-latzug-alternierend-mit-griff-am-horn');
        AddExerciseSlug('208-latzug-auf-die-brust-mit-griffstange');
        AddExerciseSlug('209-brustdruecken-stehend-mit-griffstange');
        AddExerciseSlug('210-schulterdruecken-am-horn-alternierend');
        AddExerciseSlug('211-rudern-vorgebeugt-mit-griff-am-horn');
        AddExerciseSlug('212-vorgebeugtes-rudern-mit-griff-am-horn-alternierend');
        AddExerciseSlug('213-explosives-brustdruecken-am-horn-alternierend');
        AddExerciseSlug('214-dips');
        AddExerciseSlug('215-kreuzheben-mit-griff-am-horn');
        AddExerciseSlug('216-rumaenisches-kreuzheben-mit-griff-am-horn');
        AddExerciseSlug('217-alternierende-dips-stehend');
        AddExerciseSlug('218-farmers-walk');
        AddExerciseSlug('219-wadenheben-mit-griff-am-horn');
        AddExerciseSlug('220-shrugs-alternierend-mit-griff-am-horn');
        AddExerciseSlug('221-shrugs-mit-griff-am-horn');
        AddExerciseSlug('222-fliegende-mit-seilzug-von-unten');
        AddExerciseSlug('223-ueberkopf-trizeps-extensions-mit-seilzug');
        AddExerciseSlug('224-reverse-flys-vorgebeugt-mit-seilzug');
        AddExerciseSlug('225-alterniederendes-rudern-vorgebeugt-mit-seilzug');
        AddExerciseSlug('226-schulterrotatoren-alternierend-am-seilzug');
        AddExerciseSlug('227-reverse-flys-asymmetrisch-am-seilzug');
        AddExerciseSlug('228-klimmzug-mit-griffstange');
        AddExerciseSlug('229-bankdruecken-mit-griffstange');
        AddExerciseSlug('230-bankdruecken-mit-griff-am-horn');
        AddExerciseSlug('231-alternierendes-bankdruecken-mit-griff-am-horn');
        AddExerciseSlug('232-schulterrotatoren-parallel-am-seilzug');
        AddExerciseSlug('abduktion-am-seilzug');
        AddExerciseSlug('adduktion-am-seilzug');
        AddExerciseSlug('adduktion-mit-griffband');
        AddExerciseSlug('aufrechtes-rudern-mit-breitem-griff');
        AddExerciseSlug('aufrechtes-rudern-mit-engem-griff');
        AddExerciseSlug('ausfallschritte');
        AddExerciseSlug('ausfallschritte-mit-griffband');
        AddExerciseSlug('ausfallschritte-mit-griffstange');
        AddExerciseSlug('ausfallschritte-mit-stufe');
        AddExerciseSlug('ausfallschritte-nach-vorne');
        AddExerciseSlug('aussenrotation-mit-seilzug');
        AddExerciseSlug('aussenrotation-seitlich-mit-griffband');
        AddExerciseSlug('bankdruecken-brustdruecken');
        AddExerciseSlug('bankdruecken-in-brueckenstellung');
        AddExerciseSlug('bauchcrunches-seitlich');
        AddExerciseSlug('beckenheben-liegend');
        AddExerciseSlug('beinbeuger-liegend');
        AddExerciseSlug('beinbeuger-mit-griffband');
        AddExerciseSlug('beinpresse');
        AddExerciseSlug('beinstrecker-am-seilzug');
        AddExerciseSlug('bizepscurls');
        AddExerciseSlug('bizepscurls-mit-griffband');
        AddExerciseSlug('bizepscurls-mit-griffstange-und-seilzug');
        AddExerciseSlug('bizepscurls-mit-koerpergewicht');
        AddExerciseSlug('brustdruecken-seitlich');
        AddExerciseSlug('brustdruecken-stehend');
        AddExerciseSlug('butterfly');
        AddExerciseSlug('crossover-crunch-am-seilzug');
        AddExerciseSlug('crunches');
        AddExerciseSlug('crunches-mit-griffband');
        AddExerciseSlug('dips-mit-gewicht');
        AddExerciseSlug('dips-mit-griffband');
        AddExerciseSlug('einarmige-bizepscurls');
        AddExerciseSlug('einarmige-bizepscurls-am-seilzug');
        AddExerciseSlug('einarmiger-latzug-am-seilzug');
        AddExerciseSlug('einarmiges-rudern-mit-obergriff-am-seilzug');
        AddExerciseSlug('einarmiges-trizepsdruecken');
        AddExerciseSlug('einbeinige-beinpresse');
        AddExerciseSlug('einbeinige-kniebeuge-mit-entlastung');
        AddExerciseSlug('einbeinige-kniebeugen-seitlich');
        AddExerciseSlug('einbeinige-rueckwaertige-beinpresse');
        AddExerciseSlug('einbeiniges-kreuzheben');
        AddExerciseSlug('einbeiniges-kreuzheben-einarmig');
        AddExerciseSlug('facepulls-am-seilzug');
        AddExerciseSlug('flys-einarmig-am-seilzug');
        AddExerciseSlug('hackenschmidt-kniebeuge');
        AddExerciseSlug('haengender-ruderzug-mit-angewinkelten-beinen');
        AddExerciseSlug('haengendes-beinheben-mit-angewinkelten-beinen');
        AddExerciseSlug('haengendes-beinheben-mit-gestreckten-beinen');
        AddExerciseSlug('hammer-curls');
        AddExerciseSlug('hueftheben');
        AddExerciseSlug('hueftheben-seitlich');
        AddExerciseSlug('innenrotation-mit-seilzug');
        AddExerciseSlug('innenrotation-seitlich-mit-griffband');
        AddExerciseSlug('kickbacks-am-seilzug');
        AddExerciseSlug('klimmzug-auf-die-brust');
        AddExerciseSlug('kniebeugen');
        AddExerciseSlug('kreuzheben-deadlifts-mit-gestreckten-beinen');
        AddExerciseSlug('kreuzheben-mit-griffstange-deadlift');
        AddExerciseSlug('latzug-in-den-nacken');
        AddExerciseSlug('latzug-mit-griffband');
        AddExerciseSlug('latzug-zur-brust');
        AddExerciseSlug('laufschritt-mit-griffband');
        AddExerciseSlug('liegestuetze-mit-einem-bein-im-griffband');
        AddExerciseSlug('liegestuetze-mit-griffband');
        AddExerciseSlug('liegestuetze-mit-griffband-und-griffstange');
        AddExerciseSlug('mountain-climbers');
        AddExerciseSlug('nackenheben-hinten');
        AddExerciseSlug('negativ-bankdruecken-mit-angehobenen-beinen');
        AddExerciseSlug('plank-jacks');
        AddExerciseSlug('plank-to-pike');
        AddExerciseSlug('progressives-kreuzheben-mit-griffband');
        AddExerciseSlug('recrunch-mit-griffband');
        AddExerciseSlug('rudern-einarmig');
        AddExerciseSlug('rudern-im-ausfallschritt-am-seilzug');
        AddExerciseSlug('rudern-mit-griffband');
        AddExerciseSlug('rudern-seitlich-einarmig');
        AddExerciseSlug('rudern-vorgebeugt-mit-obergriff');
        AddExerciseSlug('rudern-vorgebeugt-mit-untergriff');
        AddExerciseSlug('ruderzug-seitlich-stehend');
        AddExerciseSlug('rumpfbeugen-seitlich');
        AddExerciseSlug('rumpfrotation');
        AddExerciseSlug('rumpfrotation-am-seilzug');
        AddExerciseSlug('russian-twist-am-seilzug');
        AddExerciseSlug('schienbeinheben-sitzend');
        AddExerciseSlug('schulterdruecken');
        AddExerciseSlug('schulterdruecken-hinter-dem-kopf');
        AddExerciseSlug('schulterdruecken-hinter-dem-kopf-mit-griffband');
        AddExerciseSlug('schulterdruecken-mit-engem-griff');
        AddExerciseSlug('schulterdruecken-sitzend');
        AddExerciseSlug('schulterdruecken-sitzend-mit-angehobenen-fuessen');
        AddExerciseSlug('schulterheben-hinten');
        AddExerciseSlug('schulterheben-vorne');
        AddExerciseSlug('seitenheben-am-seilzug');
        AddExerciseSlug('seitliche-crunches-am-seilzug');
        AddExerciseSlug('stehender-ruderzug-mit-seilzug');
        AddExerciseSlug('stehendes-rudern-am-seilzug');
        AddExerciseSlug('stehendes-rudern-mit-untergriff-am-seilzug');
        AddExerciseSlug('stehendes-wadenheben');
        AddExerciseSlug('sumo-kreuzheben-deadlifts-mit-griffstange');
        AddExerciseSlug('trizepsdruecken');
        AddExerciseSlug('trizepsdruecken-am-seilzug');
        AddExerciseSlug('trizepsuebung-mit-griffband');
        AddExerciseSlug('trizepsuebung-mit-griffband-2');
        AddExerciseSlug('trizepsuebung-mit-griffband-einarmig');
        AddExerciseSlug('trizepsuebung-mit-griffband-einarmig-2');
        AddExerciseSlug('trizepsuebung-mit-griffstange-im-untergriff');
        AddExerciseSlug('trizepsuebung-mit-langem-griffband');
        AddExerciseSlug('ueberkopf-ausfallschritte');
        AddExerciseSlug('ueberkopf-kniebeugen-overhead-squats');
        AddExerciseSlug('ueberkopf-trizepsdruecken-am-seilzug');
        AddExerciseSlug('uebungen-fuer-den-trizeps');
        AddExerciseSlug('unterarm-curls-hinter-dem-ruecken');
        AddExerciseSlug('unterarm-curls-mit-obergriff');
        AddExerciseSlug('unterarmstuetz-mit-griffband');
        AddExerciseSlug('wadenheben-sitzend');
        AddExerciseSlug('wadenheben-stehend-exzentrisch');
      finally
        Exercise.Free;
      end;
    end
    else
    begin
      Query.Close;
      Query.SQL.Text := 'select id from exercises order by exercise_number, title limit 1';
      Query.Open;
      if not Query.Eof then
        FirstExerciseID := Query.FieldByName('id').AsInteger;
    end;
  finally
    Query.Free;
  end;

  Query := NewQuery;
  try
    Query.SQL.Text := 'select count(*) as profile_count from interval_profiles';
    Query.Open;
    HasProfiles := Query.FieldByName('profile_count').AsInteger > 0;
  finally
    Query.Free;
  end;

  if not HasProfiles then
  begin
    Profile := TIntervalProfile.Create;
    try
      Profile.Name := 'BIG 5';
      Profile.Category := 'BIG5';
      Profile.ExerciseID := FirstExerciseID;
      Profile.ExerciseName := '025 Bankdruecken / Brustdruecken';
      Profile.WorkSeconds := 50;
      Profile.RestSeconds := 80;
      Profile.SetCount := 4;
      Profile.MinSetCount := 4;
      Profile.DurationWeeks := 5;
      Profile.BaseWeeks := 3;
      Profile.ProgressionWeeks := 2;
      Profile.SledHeightCm := 23;
      Profile.Difficulty := 5;
      SaveProfile(Profile);
      Big5ProfileID := Profile.ID;

      Profile.ID := 0;
      Profile.Name := 'ASSISTANCE';
      Profile.Category := 'ASSISTANCE';
      Profile.ExerciseID := FirstExerciseID;
      Profile.ExerciseName := 'Assistance Zirkel';
      Profile.WorkSeconds := 40;
      Profile.RestSeconds := 45;
      Profile.SetCount := 3;
      Profile.MinSetCount := 2;
      Profile.DurationWeeks := 5;
      Profile.BaseWeeks := 3;
      Profile.ProgressionWeeks := 2;
      Profile.SledHeightCm := 20;
      Profile.Difficulty := 4;
      SaveProfile(Profile);

      Profile.ID := 0;
      Profile.Name := 'CORE';
      Profile.Category := 'CORE';
      Profile.ExerciseID := FirstExerciseID;
      Profile.ExerciseName := 'Core Routine';
      Profile.WorkSeconds := 35;
      Profile.RestSeconds := 25;
      Profile.SetCount := 4;
      Profile.MinSetCount := 3;
      Profile.DurationWeeks := 5;
      Profile.BaseWeeks := 3;
      Profile.ProgressionWeeks := 2;
      Profile.SledHeightCm := 18;
      Profile.Difficulty := 3;
      SaveProfile(Profile);
    finally
      Profile.Free;
    end;
  end
  else
  begin
    Query := NewQuery;
    try
      Query.SQL.Text := 'select id from interval_profiles order by id limit 1';
      Query.Open;
      if not Query.Eof then
        Big5ProfileID := Query.FieldByName('id').AsInteger;
    finally
      Query.Free;
    end;
  end;

  Query := NewQuery;
  try
    Query.SQL.Text := 'select count(*) as week_count from training_weeks';
    Query.Open;
    if Query.FieldByName('week_count').AsInteger = 0 then
    begin
      SeedTrainingWeek(1, Big5ProfileID);
      SeedTrainingWeek(2, Big5ProfileID);
      SeedTrainingWeek(3, Big5ProfileID);
      SeedTrainingWeek(4, Big5ProfileID);
      SeedTrainingWeek(5, Big5ProfileID);
    end;
  finally
    Query.Free;
  end;
end;

end.

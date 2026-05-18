unit Mike5.Model;

interface

uses
  System.SysUtils;

type
  TWorkoutPhase = (wpReady, wpWork, wpRest, wpFinished);

  TExercise = class
  private
    FID: Integer;
    FExerciseNumber: Integer;
    FTitle: string;
    FCategory: string;
    FPrimaryMuscle: string;
    FSecondaryMuscle: string;
    FNeedsCablePulley: Boolean;
    FNeedsBlocker: Boolean;
    FDefaultSledHeightCm: Double;
    FPageUrl: string;
    FImageUrl: string;
    FNotes: string;
  public
    constructor Create;
    function DisplayName: string;

    property ID: Integer read FID write FID;
    property ExerciseNumber: Integer read FExerciseNumber write FExerciseNumber;
    property Title: string read FTitle write FTitle;
    property Category: string read FCategory write FCategory;
    property PrimaryMuscle: string read FPrimaryMuscle write FPrimaryMuscle;
    property SecondaryMuscle: string read FSecondaryMuscle write FSecondaryMuscle;
    property NeedsCablePulley: Boolean read FNeedsCablePulley write FNeedsCablePulley;
    property NeedsBlocker: Boolean read FNeedsBlocker write FNeedsBlocker;
    property DefaultSledHeightCm: Double read FDefaultSledHeightCm write FDefaultSledHeightCm;
    property PageUrl: string read FPageUrl write FPageUrl;
    property ImageUrl: string read FImageUrl write FImageUrl;
    property Notes: string read FNotes write FNotes;
  end;

  TTrainingDay = class
  private
    FID: Integer;
    FWeekID: Integer;
    FIntervalProfileID: Integer;
    FDayIndex: Integer;
    FMuscleGroup: string;
    FExerciseID: Integer;
    FIsRestDay: Boolean;
  public
    constructor Create;
    function DayName: string;

    property ID: Integer read FID write FID;
    property WeekID: Integer read FWeekID write FWeekID;
    property IntervalProfileID: Integer read FIntervalProfileID write FIntervalProfileID;
    property DayIndex: Integer read FDayIndex write FDayIndex;
    property MuscleGroup: string read FMuscleGroup write FMuscleGroup;
    property ExerciseID: Integer read FExerciseID write FExerciseID;
    property IsRestDay: Boolean read FIsRestDay write FIsRestDay;
  end;

  TTrainingWeek = class
  private
    FID: Integer;
    FIntervalProfileID: Integer;
    FName: string;
    FSortOrder: Integer;
  public
    constructor Create;

    property ID: Integer read FID write FID;
    property IntervalProfileID: Integer read FIntervalProfileID write FIntervalProfileID;
    property Name: string read FName write FName;
    property SortOrder: Integer read FSortOrder write FSortOrder;
  end;

  TIntervalProfile = class
  private
    FID: Integer;
    FName: string;
    FExerciseID: Integer;
    FExerciseName: string;
    FCategory: string;
    FWorkSeconds: Integer;
    FRestSeconds: Integer;
    FSetCount: Integer;
    FMinSetCount: Integer;
    FDurationWeeks: Integer;
    FBaseWeeks: Integer;
    FProgressionWeeks: Integer;
    FSledHeightCm: Double;
    FDifficulty: Integer;
    FNotes: string;
  public
    constructor Create;
    function Clone: TIntervalProfile;
    function TotalWorkSeconds: Integer;
    function TotalSeconds: Integer;
    function Summary: string;

    property ID: Integer read FID write FID;
    property Name: string read FName write FName;
    property ExerciseID: Integer read FExerciseID write FExerciseID;
    property ExerciseName: string read FExerciseName write FExerciseName;
    property Category: string read FCategory write FCategory;
    property WorkSeconds: Integer read FWorkSeconds write FWorkSeconds;
    property RestSeconds: Integer read FRestSeconds write FRestSeconds;
    property SetCount: Integer read FSetCount write FSetCount;
    property MinSetCount: Integer read FMinSetCount write FMinSetCount;
    property DurationWeeks: Integer read FDurationWeeks write FDurationWeeks;
    property BaseWeeks: Integer read FBaseWeeks write FBaseWeeks;
    property ProgressionWeeks: Integer read FProgressionWeeks write FProgressionWeeks;
    property SledHeightCm: Double read FSledHeightCm write FSledHeightCm;
    property Difficulty: Integer read FDifficulty write FDifficulty;
    property Notes: string read FNotes write FNotes;
  end;

function FormatDuration(const Seconds: Integer): string;
function WorkoutPhaseText(const Phase: TWorkoutPhase): string;

implementation

constructor TExercise.Create;
begin
  inherited Create;
  FID := 0;
  FExerciseNumber := 0;
  FTitle := 'Neue Uebung';
  FCategory := 'BIG5';
  FPrimaryMuscle := '';
  FSecondaryMuscle := '';
  FNeedsCablePulley := False;
  FNeedsBlocker := False;
  FDefaultSledHeightCm := 0;
  FPageUrl := '';
  FImageUrl := '';
  FNotes := '';
end;

function TExercise.DisplayName: string;
begin
  if ExerciseNumber > 0 then
    Result := Format('%.3d %s', [ExerciseNumber, Title])
  else
    Result := Title;
end;

constructor TTrainingDay.Create;
begin
  inherited Create;
  FID := 0;
  FWeekID := 0;
  FIntervalProfileID := 0;
  FDayIndex := 1;
  FMuscleGroup := '';
  FExerciseID := 0;
  FIsRestDay := False;
end;

function TTrainingDay.DayName: string;
const
  DayNames: array[1..7] of string = ('MO', 'DI', 'MI', 'DO', 'FR', 'SA', 'SO');
begin
  if (DayIndex >= Low(DayNames)) and (DayIndex <= High(DayNames)) then
    Result := DayNames[DayIndex]
  else
    Result := '';
end;

constructor TTrainingWeek.Create;
begin
  inherited Create;
  FID := 0;
  FIntervalProfileID := 0;
  FName := 'Woche';
  FSortOrder := 0;
end;

constructor TIntervalProfile.Create;
begin
  inherited Create;
  FID := 0;
  FName := 'BIG 5';
  FExerciseID := 0;
  FExerciseName := '025 Bankdruecken / Brustdruecken';
  FCategory := 'BIG5';
  FWorkSeconds := 50;
  FRestSeconds := 80;
  FSetCount := 4;
  FMinSetCount := 4;
  FDurationWeeks := 5;
  FBaseWeeks := 3;
  FProgressionWeeks := 2;
  FSledHeightCm := 23;
  FDifficulty := 5;
  FNotes := '';
end;

function TIntervalProfile.Clone: TIntervalProfile;
begin
  Result := TIntervalProfile.Create;
  Result.ID := ID;
  Result.Name := Name;
  Result.ExerciseID := ExerciseID;
  Result.ExerciseName := ExerciseName;
  Result.Category := Category;
  Result.WorkSeconds := WorkSeconds;
  Result.RestSeconds := RestSeconds;
  Result.SetCount := SetCount;
  Result.MinSetCount := MinSetCount;
  Result.DurationWeeks := DurationWeeks;
  Result.BaseWeeks := BaseWeeks;
  Result.ProgressionWeeks := ProgressionWeeks;
  Result.SledHeightCm := SledHeightCm;
  Result.Difficulty := Difficulty;
  Result.Notes := Notes;
end;

function TIntervalProfile.Summary: string;
begin
  if MinSetCount <> SetCount then
    Result := Format('%d-%d Sets, %ds Work, %ds Rest', [MinSetCount, SetCount, WorkSeconds, RestSeconds])
  else
    Result := Format('%d Sets, %ds Work, %ds Rest', [SetCount, WorkSeconds, RestSeconds]);
end;

function TIntervalProfile.TotalSeconds: Integer;
begin
  Result := (SetCount * WorkSeconds) + ((SetCount - 1) * RestSeconds);
end;

function TIntervalProfile.TotalWorkSeconds: Integer;
begin
  Result := SetCount * WorkSeconds;
end;

function FormatDuration(const Seconds: Integer): string;
var
  Minutes: Integer;
  Rest: Integer;
begin
  Minutes := Seconds div 60;
  Rest := Seconds mod 60;
  Result := Format('%2.2d:%2.2d', [Minutes, Rest]);
end;

function WorkoutPhaseText(const Phase: TWorkoutPhase): string;
begin
  case Phase of
    wpReady:
      Result := 'BEREIT';
    wpWork:
      Result := 'TRAINIEREN';
    wpRest:
      Result := 'PAUSE';
    wpFinished:
      Result := 'FERTIG';
  else
    Result := '';
  end;
end;

end.

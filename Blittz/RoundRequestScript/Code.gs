// Called by the iOS app as the signed-in coordinator. Keep each round's files
// in user properties so a retry after a lost response resumes the same round.
function createRoundRequestForm(key, round, roster) {
  if (!/^[a-f0-9-]{36}$/i.test(key) || !Number.isInteger(round) || round < 1 ||
      !Array.isArray(roster) || !roster.length) throw new Error("Invalid round roster.");
  const title = "Blittz – Round " + round;
  return createForm_(key, title + " Requests", title + " Responses", form => {
    form.addListItem().setTitle("Name").setChoiceValues(roster).setRequired(true);
    for (let rank = 1; rank <= 3; rank++) {
      form.addListItem().setTitle("Choice " + rank)
        .setHelpText("Choose a person in the opposite role. Leave blank to skip.")
        .setChoiceValues(roster);
    }
  });
}

const INTAKE_FORM_KEY = "intake-v2";
const PREVIOUS_INTAKE_FORM_KEY = "intake-v1";
const INTAKE_TRAIT_TITLES = [
  "Which personality traits describe you best? Pick up to 5!",
  "Select the traits you are most looking for in a Big/Little! Pick up to 5"
];
const INTAKE_TRAITS = [
  "Outgoing", "Reserved", "Calm", "Energetic", "Organized", "Spontaneous",
  "Studious", "Adventurous", "Good listener", "Independent", "Funny",
  "Creative", "Patient", "Empathetic", "Reliable"
];

function configureIntakeTrait_(item) {
  item.setChoiceValues(INTAKE_TRAITS).setRequired(true)
    .setValidation(FormApp.createCheckboxValidation().requireSelectAtMost(5).build());
}

function createIntakeForm() {
  const existing = findSavedIntake_();
  const files = existing ? existing.files : createForm_(INTAKE_FORM_KEY, "Blittz – Intake Form v2", "Blittz – Intake Responses v2", form => {
    form.addListItem().setTitle("Role").setChoiceValues(["Big", "Little"]).setRequired(true);
    form.addTextItem().setTitle("Name").setRequired(true);
    form.addListItem().setTitle("Grade")
      .setChoiceValues(["Freshman", "Sophomore", "Junior", "Senior"]).setRequired(true);
    form.addMultipleChoiceItem().setTitle("Residency")
      .setChoiceValues(["In-state", "Out-of-state"]).setRequired(true);
    form.addListItem().setTitle("Major/Intended Major").setChoiceValues([
      "Accounting", "Africana Studies", "American Studies", "Anthropology",
      "Applied Artificial Intelligence (AI)", "Art History", "Asian & Middle Eastern Studies",
      "Asian & Pacific Islander American Studies", "Biology", "Business Analytics", "Chemistry",
      "Chinese Language & Culture", "Classical Studies", "Coastal & Marine Sciences",
      "Computational & Applied Mathematics & Statistics (CAMS)", "Computer Science",
      "Contemplative Studies", "Data Science", "Economics", "English", "Environment & Sustainability",
      "Finance", "French & Francophone Studies", "Gender, Sexuality, & Women's Studies", "Geology",
      "Government", "Hispanic Studies", "History", "Human Health & Physiology",
      "International Relations", "Kinesiology & Health Sciences", "Linguistics", "Marketing",
      "Mathematics", "Medieval & Renaissance Studies", "Music", "Neuroscience", "Philosophy",
      "Physics", "Psychology", "Public Health", "Public Policy", "Religious Studies",
      "Russian, East European, and Eurasian Studies", "Self-Designed Major", "Sociology",
      "Spanish", "Studio Art", "Theatre"
    ]).setRequired(true);
    form.addCheckboxItem().setTitle("Extracurriculars/Campus Involvements Outside of Chi O")
      .setChoiceValues([
        "Club Sports", "Varsity Sports", "Intramural Sports", "Dance Groups / Dance Teams",
        "A Cappella Groups", "Comedy Groups", "Theatre / Performing Arts",
        "Alma Mater Productions (AMP)", "TribeTHON", "Student Assembly", "Best Buddies",
        "Alzheimer's Buddies", "Branch Out", "Alpha Phi Omega (APO)", "Women in Business",
        "The Women's Network", "CHAARG", "Consulting Club", "Alpha Kappa Psi (AKPsi)",
        "Delta Epsilon Mu (DEM)", "International Relations Club", "Mock Trial",
        "Pre-Med / Pre-Health Organizations", "Community Service / Volunteering",
        "Student Media / Publications", "Multicultural / Cultural Organizations",
        "Religious / Faith-Based Organizations", "On-Campus Job", "Research Lab"
      ]).showOtherOption(true).setRequired(true);
    form.addCheckboxItem().setTitle("Favorite Hobbies/Interests (Pick up to 8!)")
      .setChoiceValues([
        "Working Out / Going to the Gym", "Running / Walking", "Pilates / Yoga", "Playing Sports",
        "Watching Sports", "Hiking / Outdoor Activities", "Beach / Swimming", "Rock Climbing",
        "Traveling / Exploring New Places", "Cooking / Baking", "Trying New Restaurants / Foods",
        "Coffee / Cafés", "Reading", "Writing / Journaling",
        "Arts & Crafts (Painting, Drawing, DIY, etc.)", "Photography / Videography",
        "Listening to Music / Concerts", "Singing / Playing Instruments", "Dancing",
        "Movies / TV Shows", "Video Games", "Board Games / Card Games", "Fashion / Styling",
        "Shopping / Thrifting", "Makeup / Skincare", "Social Media / Content Creation",
        "Animals / Pets", "Community Service / Volunteering", "Health / Wellness / Self-Care"
      ]).showOtherOption(true).setRequired(true)
      .setValidation(FormApp.createCheckboxValidation().requireSelectAtMost(8).build());

    for (const title of INTAKE_TRAIT_TITLES) {
      configureIntakeTrait_(form.addCheckboxItem().setTitle(title));
    }

    // Google Forms requires a manual editor step to create a true File upload item.
    // Change this question to File upload before sharing the generated form.
    form.addTextItem().setTitle("Please include a solo photo of yourself!").setRequired(true)
      .setHelpText("Paste a link to a solo photo.")
      .setValidation(FormApp.createTextValidation().requireTextIsUrl().build());
  });
  const intake = existing ? existing.form : FormApp.openById(files.formID);
  if (!intake.collectsEmail()) intake.setCollectEmail(true);
  refreshIntakeTraits_(intake);
  return files;
}

function syncIntakeTraits_(form, force = false) {
  const checkboxes = form.getItems(FormApp.ItemType.CHECKBOX);
  const items = INTAKE_TRAIT_TITLES.map(title => {
    const matches = checkboxes.filter(item => item.getTitle() === title);
    if (matches.length !== 1) throw new Error("Expected exactly one checkbox question titled: " + title);
    return matches[0].asCheckboxItem();
  });
  for (const item of items) {
    const choices = item.getChoices().map(choice => choice.getValue());
    if (force || !item.isRequired() || choices.length !== INTAKE_TRAITS.length
      || choices.some((choice, index) => choice !== INTAKE_TRAITS[index])) {
      configureIntakeTrait_(item);
    }
  }
}

// Refresh choices independently of the response import. Keep updateIntakeTraits
// as the stricter editor command for anyone who needs to see the error.
function refreshIntakeTraits_(form) {
  try {
    syncIntakeTraits_(form);
  } catch (error) {
    console.warn("Could not refresh intake traits: " + error.message);
  }
}

function findSavedIntake_() {
  const properties = PropertiesService.getUserProperties();
  let unlinked = null;
  for (const key of [INTAKE_FORM_KEY, PREVIOUS_INTAKE_FORM_KEY]) {
    const files = JSON.parse(properties.getProperty(key) || "{}");
    if (!files.formID || !files.url) continue;
    let form;
    try {
      form = FormApp.openById(files.formID);
    } catch (error) {
      if (!/no item with the given id|could not be found|does not exist|has been deleted|document is missing/i.test(String(error))) throw error;
      continue;
    }
    const destination = form.getDestinationId();
    if (destination) {
      const tab = findResponseTab_(SpreadsheetApp.openById(destination), form, isIntakeResponseTab_);
      if (tab) return { files: { ...files, sheetID: destination }, form, tab, destination };
    }
    if (!unlinked) unlinked = { files, form, tab: null, destination };
  }
  return unlinked;
}

function findResponseTab_(spreadsheet, form, matchesHeaders) {
  const formLinks = new Set([form.getEditUrl(), form.getPublishedUrl()].map(intakeFormPath_));
  const candidates = [];
  for (const sheet of spreadsheet.getSheets()) {
    let link = null;
    try {
      link = sheet.getFormUrl();
    } catch (error) {
      // Google requires edit permission for link metadata even when cells are readable.
      if (!/permission|access denied|not authorized/i.test(String(error))) throw error;
    }
    if (link) {
      if (formLinks.has(intakeFormPath_(link))) return sheet;
    } else if (/^Form Responses(?: \d+)?$/i.test(sheet.getName()) && matchesHeaders(sheet)) {
      candidates.push(sheet);
    }
  }
  // Only use header matching inside the form's own destination, and only when
  // there is exactly one candidate without a confirmed link to another form.
  return candidates.length === 1 ? candidates[0] : null;
}

function isIntakeResponseTab_(sheet) {
  const width = sheet.getLastColumn();
  if (!width) return false;
  const headers = new Set(sheet.getRange(1, 1, 1, width).getDisplayValues()[0].map(value => value.trim()));
  return ["Timestamp", "Role", "Name", "Grade", "Major/Intended Major",
    "Extracurriculars/Campus Involvements Outside of Chi O",
    "Please include a solo photo of yourself!", ...INTAKE_TRAIT_TITLES].every(title => headers.has(title))
    && (headers.has("Residency") || headers.has("Hometown"))
    && (headers.has("Favorite Hobbies/Interests (Pick up to 8!)") || headers.has("Hobbies/Interests"));
}

// Run from the Apps Script editor while signed into the account that created the intake form.
function updateIntakeTraits() {
  const { form } = requireSavedIntake_();
  syncIntakeTraits_(form, true);
  return form.getEditUrl();
}

function requireSavedIntake_() {
  const saved = findSavedIntake_();
  if (!saved) throw new Error("Create the intake form before importing responses.");
  return saved;
}

function readIntakeResponses() {
  const { form, tab, destination } = requireSavedIntake_();
  refreshIntakeTraits_(form);
  if (!destination) {
    throw new Error("The intake form has no linked spreadsheet. Open Responses in Google Forms and link a sheet.");
  }
  if (!tab) throw new Error("The linked spreadsheet has no tab connected to this intake form. Check the sheet listed under Responses in Google Forms.");
  const rows = tab.getDataRange().getDisplayValues();
  // Keep the existing Swift importer working until the new matching patch is applied.
  const legacyHeaders = new Map([
    ["Residency", "Hometown"],
    ["Favorite Hobbies/Interests (Pick up to 8!)", "Hobbies/Interests"]
  ]);
  if (rows.length) rows[0] = rows[0].map(title => legacyHeaders.get(title) || title);
  return rows;
}

function intakeFormPath_(url) {
  return url.split(/[?#]/, 1)[0]
    .replace(/^https:\/\/docs\.google\.com\/forms\/(?:u\/\d+\/)?/, "")
    .replace(/\/(?:edit|viewform)\/?$/, "");
}

function createForm_(key, formTitle, sheetTitle, addQuestions) {
  const lock = LockService.getUserLock();
  lock.waitLock(30000);
  try {
    const properties = PropertiesService.getUserProperties();
    const files = JSON.parse(properties.getProperty(key) || "{}");
    const save = () => properties.setProperty(key, JSON.stringify(files));
    let form;
    if (files.formID) {
      try {
        form = FormApp.openById(files.formID);
      } catch (error) {
        // Forms can report a permanently deleted ID as a missing item.
        // Let authorization, quota and temporary service errors reach the app.
        if (!/no item with the given id|could not be found|does not exist|has been deleted|document is missing/i.test(String(error))) throw error;
      }
    }
    if (form && files.url) return files;
    if (!form) {
      form = FormApp.create(formTitle, false);
      files.formID = form.getId();
      delete files.url;
      files.questionsReady = false;
      save();
    }

    if (!files.questionsReady) {
      // Only an unpublished, unfinished form reaches this step.
      for (const item of form.getItems().reverse()) form.deleteItem(item);
      addQuestions(form);
      files.questionsReady = true;
      save();
    }
    const spreadsheet = files.sheetID ? SpreadsheetApp.openById(files.sheetID) :
      SpreadsheetApp.create(sheetTitle);
    if (!files.sheetID) {
      files.sheetID = spreadsheet.getId();
      save();
    }
    // A fresh form has no destination to inspect. Check the response tabs
    // instead so a retry after linking can reuse the existing tab.
    const editURL = form.getEditUrl();
    const alreadyLinked = spreadsheet.getSheets().some(sheet => sheet.getFormUrl() === editURL);
    if (!alreadyLinked) {
      form.setDestination(FormApp.DestinationType.SPREADSHEET, files.sheetID);
    }
    form.setPublished(true);
    files.url = form.getPublishedUrl();
    save();
    return files;
  } finally {
    lock.releaseLock();
  }
}

function readRoundRequestRows(formID) {
  const form = FormApp.openById(formID);
  const destination = form.getDestinationId();
  if (!destination) throw new Error("Link this round's form to its response spreadsheet.");
  const tab = findResponseTab_(SpreadsheetApp.openById(destination), form, sheet => {
    const width = sheet.getLastColumn();
    if (!width) return false;
    const headers = sheet.getRange(1, 1, 1, width).getDisplayValues()[0].map(value => value.trim());
    return ["Name", "Choice 1", "Choice 2", "Choice 3"].every(title => headers.includes(title));
  });
  if (!tab) throw new Error("Couldn't identify the response tab for this round.");
  // Apps Script cannot return Date objects to the app. Keep their numeric order for duplicate ballots.
  return tab.getDataRange().getValues().map(row =>
    row.map(value => value instanceof Date ? String(value.getTime() / 86400000 + 25569) : String(value)));
}

// Older app builds call this endpoint and expect FormResponse-shaped ballots.
function readRoundRequests(formID) {
  const form = FormApp.openById(formID);
  const titles = ["Name", "Choice 1", "Choice 2", "Choice 3"];
  const items = form.getItems().filter(item => titles.includes(item.getTitle()));
  const byTitle = new Map(items.map(item => [item.getTitle(), item.getId()]));
  if (items.length !== titles.length || byTitle.size !== titles.length) {
    throw new Error("This form must contain Name and Choice 1 through Choice 3.");
  }
  return form.getResponses().sort((a, b) => a.getTimestamp() - b.getTimestamp()).map(response => {
    const answers = new Map(response.getItemResponses().map(answer =>
      [answer.getItem().getId(), answer.getResponse()]));
    return {
      name: answers.get(byTitle.get("Name")) || "",
      choices: titles.slice(1).map(title => answers.get(byTitle.get(title)) || "")
    };
  });
}

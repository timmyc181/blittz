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

function createIntakeForm() {
  return createForm_("intake-v1", "Blittz – Intake Form", "Blittz – Intake Responses", form => {
    form.addListItem().setTitle("Role").setChoiceValues(["Big", "Little"]).setRequired(true);
    form.addTextItem().setTitle("Name").setRequired(true);
    form.addListItem().setTitle("Grade")
      .setChoiceValues(["Freshman", "Sophomore", "Junior", "Senior"]).setRequired(true);
    for (const title of ["Hometown", "Major/Intended Major",
      "Extracurriculars/Campus Involvements Outside of Chi O", "Hobbies/Interests"]) {
      form.addTextItem().setTitle(title);
    }
    const traits = ["Adventurous", "Ambitious", "Athletic", "Caring", "Creative", "Easygoing",
      "Funny", "Independent", "Organized", "Outgoing", "Patient", "Thoughtful"];
    for (const title of ["Which personality traits describe you best? Pick up to 5!",
      "Select the traits you are most looking for in a Big/Little! Pick up to 5"]) {
      form.addCheckboxItem().setTitle(title).setChoiceValues(traits)
        .setValidation(FormApp.createCheckboxValidation().requireSelectAtMost(5).build());
    }
    form.addTextItem().setTitle("Please include a solo photo of yourself!")
      .setHelpText("Paste a photo link that can be viewed without signing in.")
      .setValidation(FormApp.createTextValidation().requireTextIsUrl().build());
  });
}

function readIntakeResponses() {
  const files = JSON.parse(PropertiesService.getUserProperties().getProperty("intake-v1") || "{}");
  if (!files.url) throw new Error("Create the intake form before importing responses.");
  const form = FormApp.openById(files.formID);
  const formURL = form.getEditUrl();
  const tab = SpreadsheetApp.openById(files.sheetID).getSheets()
    .find(sheet => sheet.getFormUrl() === formURL);
  if (!tab) throw new Error("The intake form’s response tab could not be found.");
  return tab.getDataRange().getDisplayValues();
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

// Preserve all three rank positions, including skipped questions.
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

### Overview
In many sororities, a “big” is an older member who serves as a mentor and friend to a newer member, known as a “little.” Each organization approaches the big-little process differently, but in Chi Omega, potential bigs and littles are matched across 8 weeks, with a new pair every week, before permanent big-little pairs are selected.

This project automates the big-little matching process by generating suggested pairings in our app (Blittz), with the goal of making the process more efficient and intentional. The system uses information collected from participant intake forms, recurring match request forms, and previous pairing history. Each potential pair is scored based on factors such as class year, personality compatibility, shared interests, extracurricular involvement, major, hometown, and match requests. The New Member Educator, the executive member responsible for overseeing the big-little process, has final say as she reviews each match and approves them. Ultimately, the goal is to create strong match suggestions for the New Member Educator, cutting down a majority of the time she spends manually matching.

### Current Process and Problems
Currently, the New Member Educator manually creates the Big/Little matches for each matching round. A few days before the matches are released, she sends out a recurring request Google Form asking each participant to list three people they would like to be matched with next. Using those responses, along with her own knowledge of the participants and previous pairings, she begins creating the matches by hand.

The process becomes increasingly difficult as the matching rounds progress. A Big and Little who have already been paired cannot be matched again, and certain pairings may also be invalid based on class year or age-gap preferences. At the same time, the New Member Educator must try to accommodate the names submitted on the request forms as well as “unspoken” preferences that may not be directly captured on the form, such as a preference for a Big who is one class year older. As more previous matches, requests, and individual preferences accumulate, there is more information to keep track of during each round.

Although each New Member Educator may approach the process differently, the same underlying challenges remain: it is time-consuming, prone to human error, and difficult to consistently balance every constraint and preference while still creating intentional pairings.

### Workflow
The app begins by prompting you for your W&M Google account and requesting permissions. This account will be used to generate the Google Forms and fetch the responses.

You are then directed to the intake view, where the intake form is generated, and you can copy the link to share it. Once everyone has filled out the intake form, you can refresh, then press continue and import them.

After the bigs and littles are imported, you see a screen representing the current round. From here, you can press a button to share the match request form for the round. As match requests come in, the app will show you the number of people who have completed the form. Tapping on this number will show a screen that tells you who has and has not completed the form.

Once everyone has filled out the form, you can press the generate button to generate the matches. These will pair everyone using our algorithm, ensuring every match is valid.

To manually adjust the pairs, you can press and hold to lift a big or little, then drag them to the person you want to swap them with.

The score for each pair shows up between the big and little. You can further inspect this by tapping on the score, which will give you a breakdown.

To create a new round, you can press the plus button in the upper right of the screen. You can swipe between rounds to look at the match history.

The settings view can be opened with the button in the bottom left corner. Here, you can view your Google account, view the bigs and littles stored in the app, and adjust the score weights. To adjust the weights, you can drag a category to make it larger or smaller.

### Matching Algorithm
The matching algorithm scores every possible big-little combination based on information collected from the intake and recurring request forms. Each pair receives a score out of 100 points, with weekly match requests, personality compatibility, class year, interests, extracurriculars, major, and residency all playing a role. Weekly match requests receive the highest weight at 25 points, followed by personality compatibility at 20 points. Class year, shared interests, and extracurricular involvement are each worth up to 15 points, while major and residency contribute up to 5 points each.

Points for weekly match requests depend on whether the request is mutual or one-sided. A mutual request earns 25 points, while a one-sided request earns 10 points. Personality compatibility is worth up to 20 points and is evaluated in both directions by comparing the traits each participant is looking for with the traits selected by the other person. Class year is worth up to 15 points, with the highest score given when the big is one class year older than the little. Shared interests and extracurricular involvement are each worth up to 15 points based on how much overlap exists between the two participants. Matching majors and residency are each worth 5 points. This is the default way points are allocated, however, it is important to note that the New Member Educator can adjust and redistribute the scoring weights within the app based on her preferences.

After scores are calculated, the algorithm removes any pairings that violate the matching rules. Big-little pairs that have already been matched in a previous round cannot be matched again, and class-year eligibility rules (which state a little cannot be in a higher grade than a big) are enforced before a pairing can be considered. The remaining valid pairings are then optimized together to create the strongest overall set of matches for the round, rather than simply assigning each person their individually highest-scoring match.

The algorithm also accounts for situations where there are unequal numbers of bigs and littles. If there are more littles than bigs, some bigs may be assigned twins. If there are more bigs than littles, some littles may be assigned co-bigs. These additional pairings still follow the same matching rules and scoring criteria so that all eligible participants can be included in the round.

### App Features
- Automated Matching - Easily generate valid pairs of bigs and littles using data from the intake form.
- Intake Form - Send out an intake form to collect information about the bigs and littles.
- Round Request Form - Collect match requests for every round. The app will show you when everyone has completed their form and singles out those who haven't.
- Google Forms Integration - Forms are generated and tracked automatically. You only have to copy the link.
- Score Breakdown - See which criteria contributed the most to a pair's score.
- Customizable Matching Weights - Control which matching criteria are most important.
- Round Management - Swipe to look at previous rounds.
### Setup
The app is released on TestFlight. To access it, we must send you an invite to your email.

You can also run this app from your own machine as a developer. Since this is an iOS application built in SwiftUI, there are a few prerequisites:

- Mac with Xcode installed
- iOS 27+ simulator installed, or an iPhone with iOS 27+
- A W&M Google account

Start by opening Xcode. When prompted to open a project, choose the Blittz.xcodeproj file inside the Blittz folder. Xcode should automatically install the Swift dependencies.

To run on the simulator, choose a simulator for the run target at the top of Xcode (when you first start Xcode, Any iOS Device will most likely be selected, which is what you need to change). With the simulator selected, press the play button to run the app.

Running on a physical iPhone is slightly more complicated the first time you set it up. Start by plugging your iPhone into your Mac. You will need to set up your iPhone and Xcode project for development. These steps essentially include:

- Putting your iPhone into developer mode.
- Changing the †arget team (click on Blittz at the project root, then Targets > Blittz > Signing & Capabilities) to your own personal team (should be your name). When you install the app for the first time on your iPhone, you will have to approve the developer on your phone by going to Settings > General > VPN & Device Management > (your email) > Trust.
### Validation
Because the current big-little process had already been completed prior to Blittz's completion, we were not able to implement the application during a live matching cycle or collect genuine metrics from participants or the New Member Educator. However, we still validated the system using mock participant data and focused on whether the application consistently followed the rules and requirements of the matching process.

We ensured that:

- Previously matched big-little pairs are not repeated in later rounds.
- Invalid class-year pairings are prevented.
- Match scores are calculated correctly based on the selected scoring weights.
- All eligible participants are included in the generated pairings, including when unequal numbers of Bigs and Littles require twins or co-bigs.
- The app correctly tracks which participants have and have not completed the recurring request form.
- Generated matches can be manually adjusted by the New Member Educator when needed.
- The overall workflow functions from form generation and participant import through match generation, review, and creation of additional rounds.

Testing with mock data allowed us to identify and correct issues in both the matching logic and the application. In the future, Blittz could be evaluated during an actual Big/Little matching cycle to measure factors such as time saved, participant satisfaction, and the quality of the generated pairings.

For missing data, the application helps identify incomplete recurring request forms by showing which participants have and have not submitted a response. This allows the New Member Educator to resolve missing submissions before generating the matches. The intake and request forms also rely heavily on required, selectable responses, which helps reduce missing information because participants cannot submit the forms without answering all required questions.

For incorrectly formatted data, many questions use dropdowns or selectable responses to reduce inconsistencies, however, some utilize free-response answers, which may be entered in different ways. Therefore, a future improvement would be to expand preprocessing that standardizes equivalent responses before the matching algorithm evaluates them.

### Limitations
The application uses quantitative factors to estimate compatibility, but it cannot be relied on solely to predict strong relationships and whether each big-little pair will ultimately be successful. The quality of the matching also relies heavily on intentional and complete responses from the forms. Therefore, incomplete or low-effort responses can reduce the strength of generated matches. Additionally, while a majority of the questions on the forms utilize drop down or selectable answers, there are a few that ask for a free-response text answer. This can create inconsistencies when participants use different wording to describe the same thing, which may prevent the algorithm from recognizing those responses as similar.

### Future Improvements
- Improve preprocessing of free-response answers in intake form.
- Add automated reminders for participants who have not completed their recurring request forms.
- Provide backup match suggestions if the New Member Educator wants to replace a suggested pairing.
- Continue refining the matching logic and app functionality based on feedback from real-world use.
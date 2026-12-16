// Interface texts of the website in both tutorial languages.
export const LANGUAGES = ['pl', 'en'];

export const TEXTS = {
  pl: {
    brand: 'rbros2 · tutoriale',
    levels: {
      basic: ['Podstawowy', 'Węzły, tematy, usługi, parametry, czas i executor - wszystko, czego potrzeba do pierwszego programu ROS 2 w Ruby.'],
      intermediate: ['Średnio zaawansowany', 'Akcje, węzły zarządzane, grupy callbacków, parametry innych węzłów i wiadomości generyczne.'],
      expert: ['Ekspercki', 'WaitSet, własne Waitable, kontenery komponentów, czas symulowany i zdarzenia QoS.'],
    },
    testing: 'Jak testujemy',
    heroTitle: 'ROS 2 w Ruby',
    heroText: 'Tutoriale gemu rbros2 - bindingów Ruby do biblioteki rclcpp (ROS 2 Jazzy). Każdy tutorial to działające skrypty, które uruchamiasz w terminalu, oraz test Cucumber, który wykonuje dokładnie te same polecenia w prawdziwym środowisku ROS 2.',
    start: 'Zacznij od pierwszego skryptu',
    allTutorials: 'Wszystkie tutoriale',
    level: 'Poziom',
    tutorials: 'Tutoriale',
    files: 'Pliki tutorialu',
    tested: 'Sprawdzone testem',
    testedText: 'Ten scenariusz Cucumber wykonuje powyższe polecenia w prawdziwym środowisku ROS 2 Jazzy i sprawdza, czy wynik jest taki, jak opisano w tutorialu:',
    copy: 'Kopiuj',
    copied: 'Skopiowano',
    missingFile: 'Brak pliku',
    notFound: 'Nie ma takiej strony',
    back: 'Wróć do listy tutoriali',
    footer: 'Tutoriale gemu rbros2 · dokumentacja na licencji CC BY-SA 4.0, kod na licencji GPL-3.0',
    switchTo: 'English',
  },
  en: {
    brand: 'rbros2 · tutorials',
    levels: {
      basic: ['Basic', 'Nodes, topics, services, parameters, time and the executor - everything you need for your first ROS 2 program in Ruby.'],
      intermediate: ['Intermediate', 'Actions, managed nodes, callback groups, parameters of other nodes and generic messages.'],
      expert: ['Expert', 'WaitSet, custom Waitables, component containers, simulated time and QoS events.'],
    },
    testing: 'How we test',
    heroTitle: 'ROS 2 in Ruby',
    heroText: 'Tutorials for the rbros2 gem - Ruby bindings for the rclcpp library (ROS 2 Jazzy). Every tutorial is a set of working scripts you run in a terminal, plus a Cucumber test that runs exactly the same commands in a real ROS 2 environment.',
    start: 'Start with the first script',
    allTutorials: 'All tutorials',
    level: 'Level',
    tutorials: 'Tutorials',
    files: 'Tutorial files',
    tested: 'Checked by a test',
    testedText: 'This Cucumber scenario runs the commands above in a real ROS 2 Jazzy environment and checks that the result is as described in the tutorial:',
    copy: 'Copy',
    copied: 'Copied',
    missingFile: 'Missing file',
    notFound: 'Page not found',
    back: 'Back to the tutorials',
    footer: 'rbros2 gem tutorials · documentation under CC BY-SA 4.0, code under GPL-3.0',
    switchTo: 'Polski',
  },
};

export const textsOf = (lang) => TEXTS[lang] || TEXTS.pl;

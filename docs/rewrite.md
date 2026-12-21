# AI rewrite / ИИ-редактор

При первом нажатии «Переписать» выберите облако или локальную модель в окне редактора. Ту же настройку можно открыть в «Настройки → ИИ-редактор». Затем укажите, что изменить, и нажмите «Переписать с ИИ». Исходник прикрепляется автоматически; результат появляется в отдельном черновике. Черновик можно поправить вручную. Слой изменится только после «Применить к слою». Закрытие окна отменяет ожидание и не изменяет слой; отмена не может отозвать уже отправленный облачный запрос.

## Лёгкий режим / Light mode

Используется [Gemini 3.5 Flash-Lite](https://aistudio.google.com/docs/models/gemini-3.5-flash-lite) через [Gemini Developer API](https://aistudio.google.com/api-reference/generate-content). Получите свой ключ в [Google AI Studio](https://aistudio.google.com/apikey) для проекта без подключённого биллинга. Вставьте ключ в приложении, нажмите «Использовать в сессии» и подтвердите «Мой проект без биллинга»; можно также передать ключ приложению через GEMINI_API_KEY. TeapotGrid не включает биллинг и не сохраняет ключ в проекте или настройках, но не может проверить настройки биллинга чужого ключа. Используйте именно проект без биллинга и учитывайте [лимиты и правила бесплатного тарифа](https://aistudio.google.com/docs/pricing#gemini-3.5-flash-lite).

Google получает только прикреплённый исходник и запрос после нажатия кнопки генерации. На бесплатном тарифе Google может использовать переданные данные для улучшения сервиса. Не отправляйте конфиденциальный текст. Наличие бесплатной квоты и региональный доступ зависят от провайдера; при ошибке приложение не переключает провайдера.

## Мощный режим / Power mode

Откройте локальный режим. Если Ollama не отвечает, воспользуйтесь кнопкой «Скачать Ollama ↗» для перехода к [официальной установке](https://ollama.com/download). Установите и запустите Ollama, вернитесь в TeapotGrid и нажмите «Проверить снова». Если Ollama уже запущена, повторная установка не нужна.

Выберите Qwen 2.5 0,5B (~398 МБ, предпочтительно для слабого компьютера) либо 1,5B (~986 МБ) и нажмите «Установить модель». Командная строка не нужна: локальная Ollama скачивает модель по запросу TeapotGrid. На экране видны этап, проценты и объём текущей основной части. Если закрыть окно, загрузка продолжится. В шапке редактора и в разделе «Управление памятью» появится индикатор: нажмите на него для подробностей или отмены. На этапе проверки файлов проценты не показываются. Загрузку можно отменить, не удаляя уже установленные модели. Если остановились на полпути, проверьте состояние и нажмите «Установить модель» снова.

TeapotGrid связывается только с Ollama на 127.0.0.1:11434 и не переключается на Gemini при сбое. После скачивания для редактирования не нужен интернет. Для полного отключения облачных функций самой Ollama см. её [настройку офлайна](https://docs.ollama.com/faq#how-do-i-disable-ollamas-cloud-features).

## English quick setup

- **Cloud:** supply your own Gemini key from an unbilled free-tier project and confirm that billing is off. Google receives the source plus your instructions only on Generate, and may use free-tier data to improve its services. Never send confidential text.
- **On device:** install Ollama from its official download page if prompted, then click Check again in AI setup. Choose an available model and click Install model. The installer shows download progress; it never falls back to cloud.
- **Editor:** the prompt and the attached source are separate. A generated draft is editable and does not change the original layer until you apply it.

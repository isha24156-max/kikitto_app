import consumer from "channels/consumer"

const channelElement = document.querySelector("#questions-channel");

if (channelElement) {
  consumer.subscriptions.create(
    {
      channel: "QuestionsChannel",
      grade_course_subject_id: channelElement.dataset.gradeCourseSubjectId
    },
    {
      connected() {
        console.log("質問一覧に接続しました");
      },

      disconnected() {
        console.log("質問一覧から切断しました");
      },

      received(data) {
        console.log("新しい質問を受信しました", data);

        window.location.reload();
      }
    }
  );
}
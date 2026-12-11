class QuestionsChannel < ApplicationCable::Channel
  def subscribed
    grade_course_subject_id = params[:grade_course_subject_id]

    stream_from "questions_#{grade_course_subject_id}"
  end

  def unsubscribed
  end
end
class WorksController < ApplicationController
  def show
    @work = Work.includes(:collection).find(params[:id])
    respond_to do |format|
      format.html
      format.json { render json: @work.as_json(except: %i[search_vector]).merge("collection" => @work.collection&.name) }
    end
  end
end
